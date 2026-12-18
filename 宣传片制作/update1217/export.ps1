$ErrorActionPreference='Stop'
. "$(Split-Path $PSScriptRoot)\env.ps1"
$out=Join-Path $final '魔法布阵-12月17日更新宣传片.mp4'
$cover=Join-Path $final '魔法布阵-12月17日更新封面.jpg'
$picture=Join-Path $PSScriptRoot 'picture.mp4'
$master=Join-Path $cut 'public\update1217\master.wav'
& $ff -v error -y -i $picture -i $master -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -ar 48000 -b:a 256k -t 86 -metadata title='魔法布阵｜12月17日更新宣传片' -metadata comment='神奇动物与新咒语 · 牌库洗回 · 1 点生命翻盘' -movflags +faststart $out
if($LASTEXITCODE){throw 'mux failed'}
& $fp -v error -show_entries 'format=duration,size,bit_rate:stream=codec_name,width,height,r_frame_rate,nb_frames,sample_rate,channels,duration,profile,pix_fmt' -of json $out | Tee-Object -FilePath "$PSScriptRoot/validate.json"
if($LASTEXITCODE){throw 'probe failed'}
& $ff -hide_banner -loglevel error -y -ss 6.4 -i $out -frames:v 1 -q:v 1 -pix_fmt yuvj444p $cover
& $ff -hide_banner -loglevel error -y -i $out -vf "select='eq(n,63)+eq(n,107)+eq(n,191)+eq(n,353)+eq(n,530)+eq(n,744)+eq(n,831)+eq(n,1038)+eq(n,1297)+eq(n,1364)+eq(n,1569)+eq(n,1651)+eq(n,1691)+eq(n,1731)+eq(n,1819)+eq(n,1873)+eq(n,1944)+eq(n,2005)+eq(n,2147)+eq(n,2221)+eq(n,2320)+eq(n,2379)+eq(n,2432)+eq(n,2531)',scale=442:248:flags=lanczos,tile=4x6" -frames:v 1 -q:v 2 "$PSScriptRoot/final-review.jpg"
if($LASTEXITCODE){throw 'review failed'}
& $ff -hide_banner -nostats -xerror -i $out -vf 'blackdetect=d=0.20:pix_th=0.08' -af 'ebur128=peak=true:framelog=verbose' -f null NUL 2> "$PSScriptRoot/decoded.log"
if($LASTEXITCODE){throw 'decode failed'}
Get-Content -LiteralPath "$PSScriptRoot/decoded.log" -Tail 19
Get-Content -LiteralPath "$PSScriptRoot/decoded.log" | Select-String 'black_start|Error|Invalid'
