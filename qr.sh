
HW_INFO=$(system_profiler SPHardwareDataType)
MODEL_NAME=$(echo "$HW_INFO" | awk -F': ' '/Model Name/ {print $2}')
MODEL_ID=$(echo "$HW_INFO" | awk -F': ' '/Model Identifier/ {print $2}')
CHIP=$(sysctl -n machdep.cpu.brand_string)
CORES=$(sysctl -n hw.ncpu)
SERIAL=$(echo "$HW_INFO" | awk -F': ' '/Serial Number/ {print $2}')
UUID=$(echo "$HW_INFO" | awk -F': ' '/Hardware UUID/ {print $2}')

GPU_INFO=$(system_profiler SPDisplaysDataType)
GPU_NAME=$(echo "$GPU_INFO" | awk -F': ' '/Chipset Model/ {print $2}' | head -n 1)
GPU_CORES=$(echo "$GPU_INFO" | awk -F': ' '/Total Number of Cores/ {print $2}' | head -n 1)
[ -n "$GPU_CORES" ] && GPU_STR="$GPU_NAME ($GPU_CORES ядер)" || GPU_STR="$GPU_NAME"

RAM_BYTES=$(sysctl -n hw.memsize)
RAM_GB=$((RAM_BYTES / 1024 / 1024 / 1024))
DISK_INFO=$(df -h / | awk 'NR==2 {print $2 " всего (" $4 " свободно)"}')

BATTERY_PCT=$(pmset -g batt | grep -Eo "\d+%" | head -n 1)
if [ -n "$BATTERY_PCT" ]; then
    PWR_INFO=$(system_profiler SPPowerDataType)
    CYCLES=$(echo "$PWR_INFO" | awk -F': ' '/Cycle Count/ {print $2}')
    CONDITION=$(echo "$PWR_INFO" | awk -F': ' '/Condition/ {print $2}')
    BATTERY_INFO="$BATTERY_PCT (циклов: ${CYCLES:-н/д}, состояние: ${CONDITION:-н/д})"
else
    BATTERY_INFO="Нет (стационарный Mac)"
fi

QR_TEXT="Модель: $MODEL_NAME ($MODEL_ID)
Чип: $CHIP ($CORES ядер)
Графика: $GPU_STR
ОЗУ: ${RAM_GB} ГБ
Диск: $DISK_INFO
Батарея: $BATTERY_INFO
Serial: $SERIAL
UUID: $UUID"

SUBTITLE="$CHIP • ${RAM_GB} ГБ ОЗУ"
FOOTER="S/N: $SERIAL"
OUTPUT_PATH="$HOME/Desktop/mac_hardware_card.png"

swift - "$QR_TEXT" "$MODEL_NAME" "$SUBTITLE" "$FOOTER" "$OUTPUT_PATH" << 'EOF'
import Cocoa
import CoreImage

let args = CommandLine.arguments
guard args.count >= 6 else { exit(1) }

let qrText = args[1]
let titleText = args[2]
let subtitleText = args[3]
let footerText = args[4]
let outputPath = args[5]

let cardWidth: CGFloat = 680
let cardHeight: CGFloat = 900


guard let data = qrText.data(using: .utf8),
      let qrFilter = CIFilter(name: "CIQRCodeGenerator") else { exit(1) }
qrFilter.setValue(data, forKey: "inputMessage")
qrFilter.setValue("H", forKey: "inputCorrectionLevel")

guard let rawQR = qrFilter.outputImage else { exit(1) }

guard let colorFilter = CIFilter(name: "CIFalseColor") else { exit(1) }
colorFilter.setValue(rawQR, forKey: "inputImage")
colorFilter.setValue(CIColor(red: 1, green: 1, blue: 1, alpha: 1), forKey: "inputColor0")
colorFilter.setValue(CIColor(red: 0, green: 0, blue: 0, alpha: 0), forKey: "inputColor1")

let scale: CGFloat = 13
guard let coloredQR = colorFilter.outputImage?.transformed(by: CGAffineTransform(scaleX: scale, y: scale)) else { exit(1) }

let qrRep = NSCIImageRep(ciImage: coloredQR)
let qrNSImage = NSImage(size: qrRep.size)
qrNSImage.addRepresentation(qrRep)

let finalImage = NSImage(size: NSSize(width: cardWidth, height: cardHeight))
finalImage.lockFocus()

guard let ctx = NSGraphicsContext.current?.cgContext else { exit(1) }


let cardRect = NSRect(x: 0, y: 0, width: cardWidth, height: cardHeight)
let bgPath = NSBezierPath(roundedRect: cardRect, xRadius: 48, yRadius: 48)
bgPath.addClip()

let bgGradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.14, green: 0.15, blue: 0.19, alpha: 1.0),
    NSColor(calibratedRed: 0.07, green: 0.08, blue: 0.10, alpha: 1.0)
])
bgGradient?.draw(in: bgPath, angle: -45)

NSColor(white: 1.0, alpha: 0.12).setStroke()
bgPath.lineWidth = 3
bgPath.stroke()


let qrBoxSize: CGFloat = 540
let qrBoxX = (cardWidth - qrBoxSize) / 2
let qrBoxY: CGFloat = 175
let qrBoxRect = NSRect(x: qrBoxX, y: qrBoxY, width: qrBoxSize, height: qrBoxSize)
let qrBoxPath = NSBezierPath(roundedRect: qrBoxRect, xRadius: 34, yRadius: 34)

NSColor(white: 1.0, alpha: 0.05).setFill()
qrBoxPath.fill()
NSColor(white: 1.0, alpha: 0.12).setStroke()
qrBoxPath.lineWidth = 2
qrBoxPath.stroke()


let qrDrawSize: CGFloat = 460
let qrRect = NSRect(
    x: (cardWidth - qrDrawSize) / 2,
    y: qrBoxY + (qrBoxSize - qrDrawSize) / 2,
    width: qrDrawSize,
    height: qrDrawSize
)

if let cgQR = qrNSImage.cgImage(forProposedRect: nil, context: nil, hints: nil) {
    ctx.saveGState()
    ctx.clip(to: qrRect, mask: cgQR)
    
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let colors = [
        NSColor(calibratedRed: 0.35, green: 0.80, blue: 1.00, alpha: 1.0).cgColor,
        NSColor(calibratedRed: 0.45, green: 0.50, blue: 1.00, alpha: 1.0).cgColor
    ] as CFArray
    
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: qrRect.minX, y: qrRect.maxY),
            end: CGPoint(x: qrRect.maxX, y: qrRect.minY),
            options: []
        )
    }
    ctx.restoreGState()
}


let logoOuterSize: CGFloat = 104
let logoOuterRect = NSRect(
    x: qrRect.midX - logoOuterSize / 2,
    y: qrRect.midY - logoOuterSize / 2,
    width: logoOuterSize,
    height: logoOuterSize
)


let outerPath = NSBezierPath(roundedRect: logoOuterRect, xRadius: 26, yRadius: 26)
NSColor(calibratedRed: 0.11, green: 0.12, blue: 0.15, alpha: 1.0).setFill()
outerPath.fill()


let padding: CGFloat = 8
let logoInnerRect = logoOuterRect.insetBy(dx: padding, dy: padding)
let innerPath = NSBezierPath(roundedRect: logoInnerRect, xRadius: 20, yRadius: 20)
NSColor(calibratedRed: 0.0, green: 0.467, blue: 1.0, alpha: 1.0).setFill()
innerPath.fill()


ctx.saveGState()
ctx.translateBy(x: logoInnerRect.minX, y: logoInnerRect.maxY)
let s = logoInnerRect.width / 24.0
ctx.scaleBy(x: s, y: -s)

let vkPath = CGMutablePath()
vkPath.move(to: CGPoint(x: 12.785, y: 17.569))
vkPath.addCurve(to: CGPoint(x: 4.5, y: 7.25), control1: CGPoint(x: 7.315, y: 17.569), control2: CGPoint(x: 4.195, y: 13.819))
vkPath.addLine(to: CGPoint(x: 7.24, y: 7.25))
vkPath.addCurve(to: CGPoint(x: 11.615, y: 14.379), control1: CGPoint(x: 7.45, y: 12.069), control2: CGPoint(x: 9.575, y: 14.109))
vkPath.addLine(to: CGPoint(x: 11.615, y: 7.25))
vkPath.addLine(to: CGPoint(x: 14.195, y: 7.25))
vkPath.addLine(to: CGPoint(x: 14.195, y: 11.319))
vkPath.addCurve(to: CGPoint(x: 17.755, y: 7.25), control1: CGPoint(x: 16.21, y: 11.102), control2: CGPoint(x: 17.125, y: 9.289))
vkPath.addLine(to: CGPoint(x: 20.335, y: 7.25))
vkPath.addCurve(to: CGPoint(x: 17.285, y: 12.379), control1: CGPoint(x: 19.935, y: 9.759), control2: CGPoint(x: 18.085, y: 11.609))
vkPath.addCurve(to: CGPoint(x: 20.895, y: 17.569), control1: CGPoint(x: 18.775, y: 13.069), control2: CGPoint(x: 20.085, y: 14.689))
vkPath.addLine(to: CGPoint(x: 18.055, y: 17.569))
vkPath.addCurve(to: CGPoint(x: 14.195, y: 13.599), control1: CGPoint(x: 17.445, y: 15.669), control2: CGPoint(x: 15.925, y: 13.849))
vkPath.addLine(to: CGPoint(x: 14.195, y: 17.569))
vkPath.addLine(to: CGPoint(x: 12.785, y: 17.569))
vkPath.closeSubpath()

ctx.setFillColor(NSColor.white.cgColor)
ctx.addPath(vkPath)
ctx.fillPath()
ctx.restoreGState()


let paragraph = NSMutableParagraphStyle()
paragraph.alignment = .center

let titleAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 34, weight: .bold),
    .foregroundColor: NSColor.white,
    .paragraphStyle: paragraph
]
let fullTitle = "  \(titleText)" as NSString
fullTitle.draw(in: NSRect(x: 30, y: 795, width: cardWidth - 60, height: 48), withAttributes: titleAttrs)

let subAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 21, weight: .medium),
    .foregroundColor: NSColor(calibratedRed: 0.65, green: 0.72, blue: 0.85, alpha: 1.0),
    .paragraphStyle: paragraph
]
(subtitleText as NSString).draw(in: NSRect(x: 30, y: 748, width: cardWidth - 60, height: 34), withAttributes: subAttrs)

let footerAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.monospacedSystemFont(ofSize: 20, weight: .regular),
    .foregroundColor: NSColor(white: 1.0, alpha: 0.45),
    .paragraphStyle: paragraph
]
(footerText as NSString).draw(in: NSRect(x: 30, y: 75, width: cardWidth - 60, height: 32), withAttributes: footerAttrs)

finalImage.unlockFocus()

guard let tiffData = finalImage.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiffData),
      let pngData = bitmap.representation(using: .png, properties: [:]) else { exit(1) }

try? pngData.write(to: URL(fileURLWithPath: outputPath))
EOF

if [ -f "$OUTPUT_PATH" ]; then
    echo "Красивая карточка с QR-кодом и логотипом VK создана: $OUTPUT_PATH"
    open "$OUTPUT_PATH"
else
    echo "Ошибка при создании карточки."
fi
