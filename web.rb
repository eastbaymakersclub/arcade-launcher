#!/usr/bin/ruby
# One launcher child owns one local server and one separate Chrome process.
require 'webrick'
require 'securerandom'

game = ARGV.first
abort 'Usage: web.rb snake|bunny|owl|frog' unless %w[snake bunny owl frog].include?(game)

dist = File.realpath(ENV.fetch('ARCADE_WEB_ROOT'))
chrome = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
profile = File.join(Dir.home, 'Library', 'Application Support', 'East Bay Arcade', 'BrowserProfile')
leave = "/return-#{SecureRandom.hex(24)}"
script = File.read(File.join(__dir__, 'bridge.js')).sub('__RETURN_PATH__', leave)
page = File.read(File.join(dist, 'index.html')).sub(/<head\b[^>]*>/i) do |head|
  "#{head}<script>#{script}</script>"
end

# Reuse the same origin for high scores whenever the port is available.
options = { BindAddress: '127.0.0.1', AccessLog: [], RequestTimeout: 4,
            Logger: WEBrick::Log.new(File::NULL), DoNotReverseLookup: true }
begin
  server = WEBrick::HTTPServer.new(options.merge(Port: 17836))
rescue Errno::EADDRINUSE
  server = WEBrick::HTTPServer.new(options.merge(Port: 0))
end
host = "127.0.0.1:#{server[:Port]}"
origin = "http://#{host}"
closing = false
server.mount_proc('/') do |req, res|
  raise WEBrick::HTTPStatus::Forbidden unless req['host'] == host
  if req.path == leave
    raise WEBrick::HTTPStatus::Forbidden unless req.request_method == 'POST' && req['origin'] == origin
    res.status = 204
    closing = true
    next
  end
  raise WEBrick::HTTPStatus::MethodNotAllowed unless %w[GET HEAD].include?(req.request_method)
  if ['/', '/index.html'].include?(req.path)
    res['Content-Type'] = 'text/html; charset=utf-8'
    res['Cache-Control'] = 'no-store'
    res['X-Frame-Options'] = 'DENY'
    res.body = page
  else
    begin
      path = File.realpath(File.join(dist, req.path))
    rescue Errno::ENOENT, Errno::ENOTDIR
      raise WEBrick::HTTPStatus::NotFound
    end
    raise WEBrick::HTTPStatus::NotFound unless path.start_with?(dist + '/') && File.file?(path)
    WEBrick::HTTPServlet::DefaultFileHandler.new(server, path).service(req, res)
  end
end

%w[TERM INT HUP].each { |signal| trap(signal) { closing = true } }
worker = Thread.new { server.start }
begin
  flags = %W[
    --user-data-dir=#{profile} --kiosk --app=#{origin}/?game=#{game}
    --no-first-run --no-default-browser-check --disable-sync --disable-translate
    --disable-infobars --disable-session-crashed-bubble --hide-crash-restore-bubble
    --start-fullscreen --autoplay-policy=no-user-gesture-required
    --overscroll-history-navigation=0 --disable-pinch --disable-background-mode
    --disable-background-timer-throttling --disable-renderer-backgrounding
    --disable-device-discovery-notifications --disable-features=Translate,AutofillServerCommunication
  ]
  pid = Process.spawn(chrome, *flags, out: File::NULL, err: File::NULL)
  loop do
    break if Process.waitpid(pid, Process::WNOHANG)
    if closing || !worker.alive?
      # On macOS the first TERM may only close the kiosk window. Reap our
      # dedicated child before releasing the controller back to the menu.
      reaped = false
      2.times do
        Process.kill('TERM', pid)
        25.times do
          sleep 0.08
          reaped = Process.waitpid(pid, Process::WNOHANG)
          break if reaped
        end
        break if reaped
      end
      unless reaped
        Process.kill('KILL', pid)
        Process.waitpid(pid)
      end
      break
    end
    sleep 0.08
  end
ensure
  server.shutdown
  worker.join
end
