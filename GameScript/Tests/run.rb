#----------------------------------------------------------------
#  run.rb
#
#  Changelog:
#      Paulinchen  2026-12-12: Ran each file in an empty folder of its own, removed after it
#      Paulinchen  2026-10-28: Copied into the Mod Framework from MGQ Online
#      Paulinchen  2026-09-30: Created
#
#----------------------------------------------------------------

# Runs every *_test.rb of this folder, each in a Ruby process of its own in an empty folder of its
# own, so nothing a file writes where it runs stays behind, and prints one line per file; a failing
# file's whole output follows it, and with -v every file's does. Ends with 1 when any file failed.
#
#   ruby GameScript/Tests/run.rb [-v]

require "open3"
require "rbconfig"
require "tmpdir"

verbose = ARGV.include?("-v")
failed = []

Dir[File.join(__dir__, "*_test.rb")].sort.each do |file|
  output, status = Dir.mktmpdir { |folder| Open3.capture2e(RbConfig.ruby, file, :chdir => folder) }
  name = File.basename(file, ".rb")
  puts "#{status.success? ? 'ok  ' : 'FAIL'} #{name.ljust(22)} #{output.lines.last.to_s.strip}"
  puts output.gsub(/^/, "     ") if verbose || !status.success?
  failed << name unless status.success?
end

puts failed.empty? ? "All test files passed." : "Failed: #{failed.join(', ')}"
exit(failed.empty? ? 0 : 1)
