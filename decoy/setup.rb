require 'fileutils'

DECOY_DIR = File.join(__dir__, "files")

def setup_decoys
  FileUtils.mkdir_p(DECOY_DIR)

  decoy_files = {
    "document1.docx"   => "Confidential business document with financial data.",
    "passwords.txt"    => "admin:password123\nroot:toor\nuser:12345",
    "bank_details.txt" => "Account: 1234567890 Balance: $50,000",
    "resume.pdf"       => "John Doe - Software Engineer - Confidential",
    "secret_keys.txt"  => "AWS_KEY=AKIAIOSFODNN7EXAMPLE\nSECRET=wJalrXUtnFEMI",
    "database.sql"     => "SELECT * FROM users; INSERT INTO accounts...",
    "backup_2024.txt"  => "BACKUP_DATA_" * 50,
    "config.txt"       => "DB_HOST=localhost\nDB_PASS=supersecret123",
  }

  decoy_files.each do |filename, content|
    path = File.join(DECOY_DIR, filename)
    File.write(path, content)
    puts "  Created: #{filename}"
  end

  puts "\n✅ #{decoy_files.length} decoy files created in #{DECOY_DIR}"
end

if __FILE__ == $0
  puts "Setting up decoy files..."
  setup_decoys
end
