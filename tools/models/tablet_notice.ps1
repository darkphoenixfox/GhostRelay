# Original vector interface for the Lazaret duty tablet. The note owns the PIN.
Add-Type -AssemblyName System.Drawing
$bmp = [Drawing.Bitmap]::new(1008,1296)
$g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.TextRenderingHint = 'AntiAliasGridFit'
function Ink($hex) { [Drawing.ColorTranslator]::FromHtml("#$hex") }
function Stroke($hex,$n=2) { [Drawing.Pen]::new((Ink $hex),$n) }
function Fill($hex) { [Drawing.SolidBrush]::new((Ink $hex)) }
function Caption($s,$x,$y,$sz,$color,$face='Consolas') {
    $font=[Drawing.Font]::new($face,$sz,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
    $g.DrawString($s,$font,(Fill $color),$x,$y)
    $font.Dispose()
}
$ice='9EFBFF'
$blue='34D9F7'
$paper='E2F8FF'
$gold='FFC076'
$bg=[Drawing.Drawing2D.LinearGradientBrush]::new([Drawing.Rectangle]::new(0,0,1008,1296),(Ink '104362'),(Ink '031321'),65.0)
$g.FillRectangle($bg,0,0,1008,1296)
$grid=Stroke '19425A' 1
for($i=0;$i -lt 1008;$i+=48){$g.DrawLine($grid,$i,142,$i,811)}
for($i=148;$i -lt 814;$i+=48){$g.DrawLine($grid,0,$i,1008,$i)}
$g.FillRectangle((Fill '071C2A'),0,0,1008,139)
$g.FillRectangle((Fill $ice),46,56,60,20)
$g.FillRectangle((Fill $ice),66,36,20,60)
for($i=0;$i -lt 4;$i++){$g.FillRectangle((Fill $ice),(866+19*$i),(76-9*$i),12,(12+9*$i))}
$g.DrawLine((Stroke $blue 3),0,140,1008,140)
Caption 'SECURE CHANNEL' 46 184 29 $blue
Caption 'MSG  /  01' 780 184 29 $gold
$g.TranslateTransform(504,476)
foreach($r in 182,215,257){$g.DrawEllipse((Stroke '347899' 3),-$r,-$r,2*$r,2*$r)}
for($i=0;$i -lt 120;$i++){
    if($i%10 -eq 0){$g.DrawLine((Stroke $ice 5),0,226,0,252)}
    else{$g.DrawLine((Stroke '499DBC' 3),0,235,0,242)}
    $g.RotateTransform(3)
}
foreach($a in 0,120,240){$g.DrawArc((Stroke $blue 9),-200,-200,400,400,$a,87)}
$g.FillEllipse((Fill '092337'),-164,-164,328,328)
$g.DrawArc((Stroke $ice 24),-57,-105,114,126,180,180)
foreach($x in -57,57){$g.DrawLine((Stroke $ice 24),$x,-42,$x,0)}
$g.FillRectangle((Fill $ice),-88,-20,176,116)
$g.FillEllipse((Fill '093354'),-19,4,38,38)
$g.FillRectangle((Fill '093354'),-9,28,18,40)
$g.ResetTransform()
foreach($x in 48,770){$g.DrawLine((Stroke '4285A0' 3),$x,476,($x+190),476)}
$g.FillRectangle((Fill '071E30'),42,805,924,329)
$g.FillRectangle((Fill $gold),42,805,10,329)
Caption 'INBOX   /   NEW NOTICE' 89 843 37 $gold
for($i=0;$i -lt 60;$i++){$g.FillRectangle((Fill '538FA9'),(52+$i*6),1191,(1+$i%4),39)}
Caption 'SECURE   /    INTERNAL' 496 1190 36 $blue
$bmp.Save((Join-Path $PWD 'assets/source/props/tablet_notice.png'),[Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()
