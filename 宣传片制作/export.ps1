. "$PSScriptRoot\env.ps1"
$out=Join-Path $final '魔法布阵-实机宣传片.mp4'
& $ff -hide_banner -v warning -y -i "$w\trailer-silent.mp4" -i "$w\master.wav" -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 256k -ar 48000 -t 72 -metadata title='魔法布阵｜实机宣传片' -movflags +faststart "$out"
if ($LASTEXITCODE) {throw 'mux failed'}
& $fp -v error -show_entries 'format=duration,size:stream=codec_name,width,height,r_frame_rate,nb_frames,sample_rate,channels,duration' -of json "$out"
& $ff -hide_banner -loglevel error -y -i "$out" -vf "select='eq(n,3)+eq(n,53)+eq(n,117)+eq(n,208)+eq(n,277)+eq(n,362)+eq(n,462)+eq(n,555)+eq(n,647)+eq(n,729)+eq(n,789)+eq(n,831)+eq(n,874)+eq(n,962)+eq(n,1118)+eq(n,1226)+eq(n,1309)+eq(n,1438)+eq(n,1522)+eq(n,1554)+eq(n,1650)+eq(n,1707)+eq(n,1836)+eq(n,1928)+eq(n,1997)+eq(n,2054)+eq(n,2090)+eq(n,2143)',scale=432:243:flags=lanczos,tile=4x7" -frames:v 1 -q:v 2 "$w\qc.jpg"
& $ff -hide_banner -i "$out" -vn -filter:a ebur128=peak=true -f null NUL 2>&1 | Select-Object -Last 15
