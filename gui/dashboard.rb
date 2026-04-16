require 'gtk3'

ALERT_LOG = File.join(__dir__, "../logs/alerts.log")
DECOY_DIR = File.join(__dir__, "../decoy/files")

class RansomwareDashboard
  def initialize
    @monitor_pid  = nil
    @event_count  = 0
    @alert_count  = 0
    @threat_level = 0
    @last_log_size = 0

    @window = Gtk::Window.new("Ransomware Detector")
    @window.set_default_size(950, 680)
    @window.set_border_width(10)
    @window.signal_connect("destroy") { stop_monitor; Gtk.main_quit }

    build_ui
    @window.show_all
    start_log_watcher
  end

  def build_ui
    main_box = Gtk::Box.new(:vertical, 10)

    # Title
    title = Gtk::Label.new
    title.set_markup("<big><b>Ransomware Behavior Detector — C + Ruby</b></big>")
    main_box.pack_start(title, expand: false, fill: false, padding: 5)

    # Buttons
    btn_box = Gtk::Box.new(:horizontal, 8)

    @start_btn = Gtk::Button.new(label: "Start Monitor")
    @start_btn.signal_connect("clicked") { start_monitor }

    @stop_btn = Gtk::Button.new(label: "Stop Monitor")
    @stop_btn.sensitive = false
    @stop_btn.signal_connect("clicked") { stop_monitor }

    @setup_btn = Gtk::Button.new(label: "Setup Decoys")
    @setup_btn.signal_connect("clicked") { setup_decoys }

    @simulate_btn = Gtk::Button.new(label: "Simulate Attack")
    @simulate_btn.signal_connect("clicked") { simulate_attack }

    @reset_btn = Gtk::Button.new(label: "Reset Decoys")
    @reset_btn.signal_connect("clicked") { reset_all }

    btn_box.pack_start(@start_btn,    expand: true, fill: true, padding: 2)
    btn_box.pack_start(@stop_btn,     expand: true, fill: true, padding: 2)
    btn_box.pack_start(@setup_btn,    expand: true, fill: true, padding: 2)
    btn_box.pack_start(@simulate_btn, expand: true, fill: true, padding: 2)
    btn_box.pack_start(@reset_btn,    expand: true, fill: true, padding: 2)

    main_box.pack_start(btn_box, expand: false, fill: false, padding: 5)

    # Threat bar
    threat_box = Gtk::Box.new(:horizontal, 10)
    threat_lbl = Gtk::Label.new("Threat Level:")

    @threat_bar = Gtk::ProgressBar.new
    @threat_bar.set_fraction(0)
    @threat_bar.set_text("SAFE")
    @threat_bar.set_show_text(true)
    @threat_bar.set_size_request(500, 28)

    @threat_label = Gtk::Label.new
    @threat_label.set_markup("<b>SAFE</b>")

    threat_box.pack_start(threat_lbl,    expand: false, fill: false, padding: 0)
    threat_box.pack_start(@threat_bar,   expand: true,  fill: true,  padding: 0)
    threat_box.pack_start(@threat_label, expand: false, fill: false, padding: 5)

    main_box.pack_start(threat_box, expand: false, fill: false, padding: 5)

    # Stats
    stats_box = Gtk::Box.new(:horizontal, 20)

    @events_val = make_stat(stats_box, "File Events",  "0")
    @alerts_val = make_stat(stats_box, "Alerts",       "0")
    @files_val  = make_stat(stats_box, "Decoy Files",  "0")
    @status_val = make_stat(stats_box, "Monitor",      "OFF")

    main_box.pack_start(stats_box, expand: false, fill: false, padding: 5)

    # Log views
    log_box = Gtk::Box.new(:horizontal, 10)

    # Alert log
    left_box = Gtk::Box.new(:vertical, 5)
    left_lbl = Gtk::Label.new
    left_lbl.set_markup("<b>Alert Log</b>")
    @alert_view = Gtk::TextView.new
    @alert_view.editable = false
    @alert_view.set_monospace(true)
    @alert_view.wrap_mode = :word
    left_scroll = Gtk::ScrolledWindow.new
    left_scroll.set_policy(:automatic, :automatic)
    left_scroll.set_size_request(450, 300)
    left_scroll.add(@alert_view)
    left_box.pack_start(left_lbl,    expand: false, fill: false, padding: 0)
    left_box.pack_start(left_scroll, expand: true,  fill: true,  padding: 0)

    # Event log
    right_box = Gtk::Box.new(:vertical, 5)
    right_lbl = Gtk::Label.new
    right_lbl.set_markup("<b>Event Log</b>")
    @event_view = Gtk::TextView.new
    @event_view.editable = false
    @event_view.set_monospace(true)
    @event_view.wrap_mode = :word
    right_scroll = Gtk::ScrolledWindow.new
    right_scroll.set_policy(:automatic, :automatic)
    right_scroll.set_size_request(450, 300)
    right_scroll.add(@event_view)
    right_box.pack_start(right_lbl,    expand: false, fill: false, padding: 0)
    right_box.pack_start(right_scroll, expand: true,  fill: true,  padding: 0)

    log_box.pack_start(left_box,  expand: true, fill: true, padding: 0)
    log_box.pack_start(right_box, expand: true, fill: true, padding: 0)
    main_box.pack_start(log_box, expand: true, fill: true, padding: 5)

    # Status
    @status = Gtk::Label.new("Ready — click Setup Decoys then Start Monitor")
    main_box.pack_start(@status, expand: false, fill: false, padding: 5)

    @window.add(main_box)
  end

  def make_stat(parent, label, value)
    box = Gtk::Box.new(:vertical, 2)
    box.set_border_width(8)
    lbl = Gtk::Label.new(label)
    val = Gtk::Label.new
    val.set_markup("<big><b>#{value}</b></big>")
    box.pack_start(lbl, expand: false, fill: false, padding: 0)
    box.pack_start(val, expand: false, fill: false, padding: 0)
    parent.pack_start(box, expand: true, fill: true, padding: 5)
    val
  end

  def start_monitor
    unless Dir.exist?(DECOY_DIR) && !Dir.glob("#{DECOY_DIR}/*").empty?
      @status.set_text("Setup decoy files first!")
      return
    end
    @monitor_pid = spawn("./core/monitor")
    @start_btn.sensitive = false
    @stop_btn.sensitive  = true
    @status_val.set_markup("<big><b>ON</b></big>")
    @status.set_text("Monitor running — PID: #{@monitor_pid}")
    update_file_count
  end

  def stop_monitor
    if @monitor_pid
      Process.kill("TERM", @monitor_pid) rescue nil
      @monitor_pid = nil
    end
    @start_btn.sensitive = true
    @stop_btn.sensitive  = false
    @status_val.set_markup("<big><b>OFF</b></big>")
    @status.set_text("Monitor stopped")
  end

  def setup_decoys
    system("ruby decoy/setup.rb")
    update_file_count
    @status.set_text("Decoy files ready!")
  end

  def simulate_attack
    unless @monitor_pid
      @status.set_text("Start the monitor first!")
      return
    end
    @status.set_text("Simulating ransomware attack...")
    Thread.new { system("ruby simulator/fake_ransomware.rb") }
  end

  def reset_all
    system("ruby decoy/setup.rb")
    @threat_level = 0
    @event_count  = 0
    @alert_count  = 0
    @last_log_size = 0
    @threat_bar.set_fraction(0)
    @threat_bar.set_text("SAFE")
    @threat_label.set_markup("<b>SAFE</b>")
    @events_val.set_markup("<big><b>0</b></big>")
    @alerts_val.set_markup("<big><b>0</b></big>")
    @alert_view.buffer.text = ""
    @event_view.buffer.text = ""
    update_file_count
    @status.set_text("Reset complete — ready for next test!")
  end

  def update_file_count
    count = Dir.glob("#{DECOY_DIR}/*").length rescue 0
    @files_val.set_markup("<big><b>#{count}</b></big>")
  end

  def start_log_watcher
    GLib::Timeout.add(500) do
      if File.exist?(ALERT_LOG)
        current_size = File.size(ALERT_LOG)
        if current_size > @last_log_size
          process_log(File.read(ALERT_LOG))
          @last_log_size = current_size
        end
      end
      true
    end
  end

  def process_log(content)
    alerts = []
    events = []

    content.each_line do |line|
      parts = line.strip.split("|")
      next if parts.empty?
      case parts[0]
      when "ALERT"
        @alert_count += 1
        alerts << "ALERT #{@alert_count}\nTime: #{parts[1]}\nFile: #{parts[2]}\n\n"
        @threat_level = [@threat_level + 30, 100].min
        update_threat_bar
        @alerts_val.set_markup("<big><b>#{@alert_count}</b></big>")
      when "EVENT"
        @event_count += 1
        events << "#{@event_count}. #{parts[1]} → #{parts[2]}\n"
        @events_val.set_markup("<big><b>#{@event_count}</b></big>")
      end
    end

    @alert_view.buffer.text = alerts.join unless alerts.empty?
    @event_view.buffer.text = events.join unless events.empty?
    Gtk.main_iteration while Gtk.events_pending?
  end

  def update_threat_bar
    @threat_bar.set_fraction(@threat_level / 100.0)
    if @threat_level >= 90
      @threat_bar.set_text("CRITICAL")
      @threat_label.set_markup("<b>CRITICAL</b>")
    elsif @threat_level >= 60
      @threat_bar.set_text("HIGH")
      @threat_label.set_markup("<b>HIGH</b>")
    elsif @threat_level >= 30
      @threat_bar.set_text("MEDIUM")
      @threat_label.set_markup("<b>MEDIUM</b>")
    end
  end

  def run
    Gtk.main
  end
end
