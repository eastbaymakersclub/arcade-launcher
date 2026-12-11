# Set up a disposable game site and a child that needs a second TERM, as Chrome
# can on macOS. Exercise the real web helper without opening any browser.
require 'tmpdir'
require 'fileutils'
require 'net/http'
require 'timeout'
Dir.mktmpdir('arcade-test-') do |root|
  Dir.mkdir("#{root}/kiosk_site")
  Dir.mkdir("#{root}/kiosk_site/dist")
  File.write("#{root}/kiosk_site/dist/index.html", '<html><head></head><body></body></html>')
  File.write("#{root}/test-child", <<~'RUBY')
    #!/usr/bin/ruby
    count = 0
    trap('TERM') { count+=1; exit 0 if count>=2 }
    File.write(File.join(Dir.home,'ready'),ARGV.grep(/^--app=/).first.split('=',2).last)
    sleep 20
  RUBY
  File.chmod(0755, "#{root}/test-child")
  FileUtils.cp(File.expand_path('../bridge.js',__dir__),root)
  code = File.read(File.expand_path('../web.rb',__dir__))
  File.write("#{root}/web.rb",code.sub('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',"#{root}/test-child"))
  pid = spawn({'HOME'=>root, 'ARCADE_WEB_ROOT'=>"#{root}/kiosk_site/dist"},'/usr/bin/ruby',"#{root}/web.rb",'snake')
  Timeout.timeout(12) do
    sleep 0.05 until File.file?("#{root}/ready")
    url = URI(File.read("#{root}/ready"))
    html = Net::HTTP.get(url)
    uri = html[%r{/return-[a-f0-9]{48}}]
    raise "no bridge" unless uri
    %W[http://other.example http://127.0.0.1:#{url.port}].zip(%w[403 204]).each do |origin, status|
      req = Net::HTTP::Post.new(uri)
      req['Origin'] = origin
      res = Net::HTTP.start(url.host,url.port) { |http| http.request(req) }
      raise "got #{res.code}" unless res.code==status
    end
    _, result = Process.wait2(pid)
    raise "helper failed" unless result.success?
    puts "PASS isolated game page, return authorization and delayed child exit"
  end
end
