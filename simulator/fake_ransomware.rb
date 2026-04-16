require 'base64'

DECOY_DIR = File.join(__dir__, "../decoy/files")

puts "[RANSOMWARE] Starting encryption simulation..."
puts "[RANSOMWARE] Targeting: #{DECOY_DIR}"

files = Dir.glob(File.join(DECOY_DIR, "*"))

if files.empty?
  puts "[ERROR] No decoy files found! Run: ruby decoy/setup.rb first"
  exit 1
end

puts "[RANSOMWARE] Found #{files.length} files to encrypt..."
sleep(1)

files.each do |filepath|
  filename = File.basename(filepath)
  content  = File.read(filepath)

  # Simulate encryption
  encrypted = Base64.encode64(content)
  new_content = "===ENCRYPTED===\n#{encrypted}===END==="

  File.write(filepath, new_content)
  puts "[RANSOMWARE] Encrypted: #{filename}"

  sleep(0.5)
end

puts "[RANSOMWARE] All files encrypted!"
puts "[RANSOMWARE] Send 1 Bitcoin to unlock..."
