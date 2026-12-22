HW_INFO=$(system_profiler SPHardwareDataType)
MODEL_NAME=$(echo "$HW_INFO" | awk -F': ' '/Model Name/ {print $2}')
MODEL_ID=$(echo "$HW_INFO" | awk -F': ' '/Model Identifier/ {print $2}')
SERIAL=$(echo "$HW_INFO" | awk -F': ' '/Serial Number/ {print $2}')

# 1. Ищем маркетинговое название с годом выпуска в локальном кэше macOS
MARKETING_NAME=$(defaults read ~/Library/Preferences/com.apple.SystemProfiler.plist "CPU Names" 2>/dev/null | awk -F'"' 'NR==2 {print $4}')
if [ -z "$MARKETING_NAME" ]; then
  MARKETING_NAME=$(plutil -extract "0.product-description" raw -o - /System/Library/PrivateFrameworks/ServerInformation.framework/Versions/A/Resources/en.lproj/SIMachineAttributes.plist 2>/dev/null)
fi

# 2. Если локально года нет, запрашиваем официальное название у сервера Apple по коду модели из S/N
if [ -z "$MARKETING_NAME" ] || [[ ! "$MARKETING_NAME" =~ 20[0-9]{2} ]]; then
  SN_CODE=$(echo "$SERIAL" | tail -c 5)
  [ ${#SERIAL} -eq 10 ] && SN_CODE=${SERIAL:0:4}
  APPLE_XML=$(curl -s --max-time 3 "https://apple.com")
  FETCHED_NAME=$(echo "$APPLE_XML" | sed -n 's/.*<configCode>\(.*\)<\/configCode>.*/\1/p')
  if [ -n "$FETCHED_NAME" ]; then
    MARKETING_NAME="$FETCHED_NAME"
  fi
fi

DISPLAY_MODEL=${MARKETING_NAME:-$MODEL_NAME}
MODEL_YEAR=$(echo "$DISPLAY_MODEL" | grep -Eo "20[0-9]{2}" | tail -n 1)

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

YEAR_LINE=""
if [ -n "$MODEL_YEAR" ]; then
  YEAR_LINE="Год выпуска: $MODEL_YEAR
"
fi

# Формируем текст QR-кода строго без UUID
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
  <text x="340" y="92" text-anchor="middle" fill="#ffffff" font-family="-apple-system, BlinkMacSystemFont, 'SF Pro Display', sans-serif" font-size="26" font-weight="700"> $TITLE_XML</text>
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
