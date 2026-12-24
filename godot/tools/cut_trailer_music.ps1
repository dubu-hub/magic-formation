# Cut the clean score of the 12/17 trailer, not the mix with UI impacts.
# The end of the preceding section fades into the loop head; duration stays exact.
param([string]$Ffmpeg='ffmpeg', [string]$Score="$PSScriptRoot/../../宣传片制作/update1217/score.wav")
$ErrorActionPreference='Stop'
$out=New-Item -ItemType Directory -Force "$PSScriptRoot/../assets/music"
function Export-Loop($name, $start, $end) {
    # Put the crossfade at the beginning so the seam itself is contiguous.
    $filter="[0:a]asplit=2[tail][main];[tail]atrim=start=${end}:duration=0.25,asetpts=PTS-STARTPTS[a];[main]atrim=start=${start}:end=${end},asetpts=PTS-STARTPTS[b];[a][b]acrossfade=d=0.25:c1=tri:c2=tri,volume=4dB[loop]"
    & $Ffmpeg -v error -y -i $Score -filter_complex $filter -map '[loop]' -c:a libvorbis -q:a 5 "$out/$name.ogg"
    if ($LASTEXITCODE) { throw "Failed to cut $name" }
}
Export-Loop 'folio' 0 46
Export-Loop 'duel' 46 70
