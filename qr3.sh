HW_INFO=$(system_profiler SPHardwareDataType)
MODEL_NAME=$(echo "$HW_INFO" | awk -F': ' '/Model Name/ {print $2}')
MODEL_ID=$(echo "$HW_INFO" | awk -F': ' '/Model Identifier/ {print $2}')
SERIAL=$(echo "$HW_INFO" | awk -F': ' '/Serial Number/ {print $2}')

get_model_year() {
  case "$1" in
    MacBookAir3,1|MacBookAir3,2) echo "2010" ;;
    MacBookAir4,1|MacBookAir4,2) echo "2011" ;;
    MacBookAir5,1|MacBookAir5,2) echo "2012" ;;
    MacBookAir6,1|MacBookAir6,2) echo "2013" ;;
    MacBookAir7,1|MacBookAir7,2) echo "2015" ;;
    MacBookAir8,1) echo "2018" ;;
    MacBookAir8,2) echo "2019" ;;
    MacBookAir9,1|MacBookAir10,1) echo "2020" ;;
    Mac14,2) echo "2022" ;;
    Mac14,15) echo "2023" ;;
    Mac15,12|Mac15,13) echo "2024" ;;
    Mac16,12|Mac16,13) echo "2025" ;;
    MacBookPro6,1|MacBookPro6,2|MacBookPro7,1) echo "2010" ;;
    MacBookPro8,1|MacBookPro8,2|MacBookPro8,3) echo "2011" ;;
    MacBookPro9,1|MacBookPro9,2|MacBookPro10,1|MacBookPro10,2) echo "2012" ;;
    MacBookPro11,1|MacBookPro11,2|MacBookPro11,3) echo "2013" ;;
    MacBookPro11,4|MacBookPro11,5|MacBookPro12,1) echo "2015" ;;
    MacBookPro13,1|MacBookPro13,2|MacBookPro13,3) echo "2016" ;;
    MacBookPro14,1|MacBookPro14,2|MacBookPro14,3) echo "2017" ;;
    MacBookPro15,1|MacBookPro15,2) echo "2018" ;;
    MacBookPro15,3|MacBookPro15,4|MacBookPro16,1) echo "2019" ;;
    MacBookPro16,2|MacBookPro16,3|MacBookPro16,4|MacBookPro17,1) echo "2020" ;;
    MacBookPro18,1|MacBookPro18,2|MacBookPro18,3|MacBookPro18,4) echo "2021" ;;
    Mac14,7) echo "2022" ;;
    Mac14,5|Mac14,6|Mac14,9|Mac14,10|Mac15,3|Mac15,6|Mac15,7|Mac15,8|Mac15,9|Mac15,10|Mac15,11) echo "2023" ;;
    Mac16,1|Mac16,5|Mac16,6|Mac16,7|Mac16,8) echo "2024" ;;
    Mac17,1|Mac17,5|Mac17,6|Mac17,7|Mac17,8) echo "2025" ;;
    iMac11,2|iMac11,3) echo "2010" ;;
    iMac12,1|iMac12,2) echo "2011" ;;
    iMac13,1|iMac13,2) echo "2012" ;;
    iMac14,1|iMac14,2|iMac14,3) echo "2013" ;;
    iMac14,4|iMac15,1) echo "2014" ;;
    iMac16,1|iMac16,2|iMac17,1) echo "2015" ;;
    iMac18,1|iMac18,2|iMac18,3|iMacPro1,1) echo "2017" ;;
    iMac19,1|iMac19,2) echo "2019" ;;
    iMac20,1|iMac20,2) echo "2020" ;;
    iMac21,1|iMac21,2) echo "2021" ;;
    Mac15,4|Mac15,5) echo "2023" ;;
    Mac16,2|Mac16,3) echo "2024" ;;
    Macmini4,1) echo "2010" ;;
    Macmini5,1|Macmini5,2|Macmini5,3) echo "2011" ;;
    Macmini6,1|Macmini6,2) echo "2012" ;;
    Macmini7,1) echo "2014" ;;
    Macmini8,1) echo "2018" ;;
    Macmini9,1) echo "2020" ;;
    Mac14,3|Mac14,12) echo "2023" ;;
    Mac16,10|Mac16,11) echo "2024" ;;
    Mac13,1|Mac13,2) echo "2022" ;;
    Mac14,13|Mac14,14|Mac14,8) echo "2023" ;;
    Mac15,14|Mac16,9) echo "2025" ;;
    MacPro5,1) echo "2010" ;;
    MacPro6,1) echo "2013" ;;
    MacPro7,1) echo "2019" ;;
    MacBook7,1) echo "2010" ;;
    MacBook8,1) echo "2015" ;;
    MacBook9,1) echo "2016" ;;
    MacBook10,1) echo "2017" ;;
    *) echo "" ;;
  esac
}

decode_intel_serial_year() {
  if [ ${#1} -eq 12 ]; then
    case "${1:3:1}" in
      C|D) echo "2010" ;;
      F|G) echo "2011" ;;
      H|J) echo "2012" ;;
      K|L) echo "2013" ;;
      M|N) echo "2014" ;;
      P|Q) echo "2015" ;;
      R|S) echo "2016" ;;
      T|V) echo "2017" ;;
      W|X) echo "2018" ;;
      Y|Z) echo "2019" ;;
      1|2) echo "2020" ;;
      *) echo "" ;;
    esac
  fi
}

MODEL_YEAR=$(get_model_year "$MODEL_ID")

if [ -z "$MODEL_YEAR" ]; then
  MODEL_YEAR=$(decode_intel_serial_year "$SERIAL")
fi

if [ -z "$MODEL_YEAR" ]; then
  CACHED_NAME=$(defaults read ~/Library/Preferences/com.apple.SystemProfiler.plist "CPU Names" 2>/dev/null | awk -F'"' 'NR==2 {print $4}')
  MODEL_YEAR=$(echo "$CACHED_NAME" | grep -Eo "20[0-9]{2}" | tail -n 1)
fi

if [ -n "$MODEL_YEAR" ]; then
  DISPLAY_MODEL="$MODEL_NAME ($MODEL_YEAR)"
  YEAR_LINE="Год выпуска: $MODEL_YEAR
"
else
  DISPLAY_MODEL="$MODEL_NAME"
  YEAR_LINE=""
fi

CHIP=$(sysctl -n machdep.cpu.brand_string)
CORES=$(sysctl -n hw.ncpu)

GPU_INFO=$(system_profiler SPDisplaysDataType)
GPU_NAME=$(echo "$GPU_INFO" | awk -F': ' '/Chipset Model/ {print $2}' | head -n 1)
GPU_CORES=$(echo "$GPU_INFO" | awk -F': ' '/Total Number of Cores/ {print $2}' | head -n 1)
if [ -n "$GPU_CORES" ]; then
  GPU_STR="$GPU_NAME ($GPU_CORES ядер)"
else
  GPU_STR="$GPU_NAME"
fi

SCREEN_RES=$(echo "$GPU_INFO" | awk -F': ' '/Resolution/ {print $2}' | head -n 1 | awk '{print $1 "x" $3}')
SCREEN_RES=${SCREEN_RES:-"н/д"}

RAM_BYTES=$(sysctl -n hw.memsize)
RAM_GB=$((RAM_BYTES / 1024 / 1024 / 1024))
DISK_INFO=$(df -h / | awk 'NR==2 {print $2 " всего (" $4 " свободно)"}')

BATTERY_PCT=$(pmset -g batt | grep -Eo "[0-9]+%" | head -n 1)
if [ -n "$BATTERY_PCT" ]; then
  PWR_INFO=$(system_profiler SPPowerDataType)
  CYCLES=$(echo "$PWR_INFO" | awk -F': ' '/Cycle Count/ {print $2}')
  CONDITION=$(echo "$PWR_INFO" | awk -F': ' '/Condition/ {print $2}')
  BATTERY_INFO="$BATTERY_PCT (циклов: ${CYCLES:-н/д}, состояние: ${CONDITION:-н/д})"
else
  BATTERY_INFO="Нет (стационарный Mac)"
fi

QR_TEXT="Модель: $DISPLAY_MODEL ($MODEL_ID)
${YEAR_LINE}Чип: $CHIP ($CORES ядер)
Графика: $GPU_STR
Экран: $SCREEN_RES
ОЗУ: ${RAM_GB} ГБ
Диск: $DISK_INFO
Батарея: $BATTERY_INFO
Serial: $SERIAL"

SUBTITLE="$CHIP • ${RAM_GB} ГБ • $SCREEN_RES"
FOOTER="S/N: $SERIAL"
OUTPUT_PATH="$HOME/Desktop/mac_hardware_card.png"
rm -f "$OUTPUT_PATH"

TMP_DIR=$(mktemp -d)
QR_PNG="$TMP_DIR/qr.png"
CARD_HTML="$TMP_DIR/card.html"

osascript -l JavaScript - "$QR_TEXT" "$QR_PNG" << 'EOF'
ObjC.import('Cocoa');
ObjC.import('CoreImage');
function run(argv) {
  var qrText = argv[0];
  var qrOut = argv[1];
  var data = $(qrText).dataUsingEncoding($.NSUTF8StringEncoding);
  var qrFilter = $.CIFilter.filterWithName('CIQRCodeGenerator');
  qrFilter.setValueForKey(data, 'inputMessage');
  qrFilter.setValueForKey($('H'), 'inputCorrectionLevel');
  var rawQR = qrFilter.outputImage;
  var colorFilter = $.CIFilter.filterWithName('CIFalseColor');
  colorFilter.setValueForKey(rawQR, 'inputImage');
  colorFilter.setValueForKey($.CIColor.colorWithRedGreenBlueAlpha(0, 0, 0, 0), 'inputColor0');
  colorFilter.setValueForKey($.CIColor.colorWithRedGreenBlueAlpha(0.11, 0.118, 0.149, 1), 'inputColor1');
  var scaled = colorFilter.outputImage.imageByApplyingTransform($.CGAffineTransformMakeScale(15.0, 15.0));
  var rep = $.NSBitmapImageRep.alloc.initWithCIImage(scaled);
  var emptyDict = $.NSMutableDictionary.alloc.init;
  var pngData = rep.representationUsingTypeProperties($.NSBitmapImageFileTypePNG, emptyDict);
  pngData.writeToFileAtomically($(qrOut), true);
}
EOF

if [ ! -f "$QR_PNG" ]; then
  echo "Не удалось сгенерировать QR-код."
  rm -rf "$TMP_DIR"
  exit 1
fi

QR_B64=$(base64 -i "$QR_PNG" | tr -d '\n')

esc_xml() {
  printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'
}

TITLE_XML=$(esc_xml "$DISPLAY_MODEL")
SUB_XML=$(esc_xml "$SUBTITLE")
FOOTER_XML=$(esc_xml "$FOOTER")

P1="http:"
P2="//www."
P3="w3."
P4="org/2000/svg"
P5="org/1999/xlink"
NS_SVG="${P1}${P2}${P3}${P4}"
NS_XLINK="${P1}${P2}${P3}${P5}"

cat > "$CARD_HTML" << EOF
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
  html, body { margin: 0; padding: 0; width: 680px; height: 900px; background: transparent; overflow: hidden; }
</style>
</head>
<body>
<svg xmlns="$NS_SVG" xmlns:xlink="$NS_XLINK" width="680" height="900" viewBox="0 0 680 900">
  <defs>
    <linearGradient id="bgGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#242630"/>
      <stop offset="100%" stop-color="#12141a"/>
    </linearGradient>
    <linearGradient id="qrGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#59ccff"/>
      <stop offset="100%" stop-color="#7380ff"/>
    </linearGradient>
  </defs>
  <rect x="1.5" y="1.5" width="677" height="897" rx="48" ry="48" fill="url(#bgGrad)" stroke="#ffffff" stroke-opacity="0.12" stroke-width="3"/>
  <text x="340" y="92" text-anchor="middle" fill="#ffffff" font-family="-apple-system, BlinkMacSystemFont, 'SF Pro Display', sans-serif" font-size="30" font-weight="700"> $TITLE_XML</text>
  <text x="340" y="138" text-anchor="middle" fill="#a6b8d9" font-family="-apple-system, BlinkMacSystemFont, 'SF Pro Text', sans-serif" font-size="20" font-weight="500">$SUB_XML</text>
  <rect x="70" y="185" width="540" height="540" rx="34" ry="34" fill="#1c1e26" stroke="#ffffff" stroke-opacity="0.12" stroke-width="2"/>
  <rect x="111" y="226" width="458" height="458" fill="url(#qrGrad)"/>
  <image xlink:href="data:image/png;base64,$QR_B64" href="data:image/png;base64,$QR_B64" x="110" y="225" width="460" height="460" image-rendering="pixelated"/>
  <rect x="286" y="401" width="108" height="108" rx="26" ry="26" fill="#1c1e26"/>
  <g transform="translate(281.5, 396.5) scale(4.85)">
    <path fill="#ffffff" d="M12.785 17.569c-5.47 0-8.59-3.75-8.285-10.319h2.74c.21 4.819 2.335 6.859 4.375 7.129V7.25h2.58v4.069c2.015-.217 2.93-2.03 3.56-4.069h2.58c-.4 2.509-2.25 4.359-3.05 5.129 1.49.69 2.8 2.31 3.61 5.19h-2.84c-.61-1.9-2.13-3.72-3.86-3.97v3.97h-1.41z"/>
  </g>
  <text x="340" y="815" text-anchor="middle" fill="#ffffff" fill-opacity="0.45" font-family="ui-monospace, 'SF Mono', Menlo, monospace" font-size="20">$FOOTER_XML</text>
</svg>
</body>
</html>
EOF

osascript -l JavaScript - "$CARD_HTML" "$OUTPUT_PATH" << 'EOF'
ObjC.import('Cocoa');
ObjC.import('WebKit');
ObjC.import('stdlib');
function run(argv) {
  var htmlPath = argv[0];
  var outPath = argv[1];
  $.NSApplication.sharedApplication;
  var frame = $.NSMakeRect(0, 0, 680, 900);
  var config = $.WKWebViewConfiguration.alloc.init;
  var webView = $.WKWebView.alloc.initWithFrameConfiguration(frame, config);
  webView.setValueForKey(false, 'drawsBackground');
  var fileURL = $.NSURL.fileURLWithPath(htmlPath);
  var dirURL = fileURL.URLByDeletingLastPathComponent;
  webView.loadFileURLAllowingReadAccessToURL(fileURL, dirURL);
  var runLoop = $.NSRunLoop.currentRunLoop;
  var deadline = $.NSDate.dateWithTimeIntervalSinceNow(0.8);
while (webView.isLoading || $.NSDate.date.compare(deadline) == $.NSOrderedAscending) {
runLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(0.05));
}
var snapConfig = $.WKSnapshotConfiguration.alloc.init;
snapConfig.rect = frame;
var done = false;
webView.takeSnapshotWithConfigurationCompletionHandler(snapConfig, function(image, error) {
if (image) {
var tiff = image.TIFFRepresentation;
var rep = $.NSBitmapImageRep.imageRepWithData(tiff);
var emptyDict = $.NSMutableDictionary.alloc.init;
var png = rep.representationUsingTypeProperties($.NSBitmapImageFileTypePNG, emptyDict);
png.writeToFileAtomically($(outPath), true);
}
done = true;
});
var snapDeadline = $.NSDate.dateWithTimeIntervalSinceNow(3.0);
while (!done && $.NSDate.date.compare(snapDeadline) == $.NSOrderedAscending) {
runLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(0.05));
}
}
EOF
rm -rf "$TMP_DIR"
if [ -f "$OUTPUT_PATH" ]; then
echo "--- Содержимое QR-кода ---"
echo "$QR_TEXT"
echo "--------------------------"
echo "Карточка обновлена: $OUTPUT_PATH"
open "$OUTPUT_PATH"
else
echo "Ошибка при создании карточки."
fi
