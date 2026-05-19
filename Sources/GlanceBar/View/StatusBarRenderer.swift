import AppKit

/// 把两行文本渲染成 NSImage，赋给 NSStatusItem.button.image。
///
/// 关键：`isTemplate = true` 让图片随系统暗/亮模式自动反色。
/// 字号 9pt，行距 1pt，等宽数字（monospacedDigitSystemFont），高度 22pt 够塞两行。
public enum StatusBarRenderer {

    /// 菜单栏给的高度上限（标准菜单栏 ~22pt）。
    private static let height: CGFloat = 22.0
    /// 字号（小一点能塞下两行）
    private static let fontSize: CGFloat = 10.0
    /// 行距
    private static let lineSpacing: CGFloat = 0.0
    /// 左右边距
    private static let horizontalPadding: CGFloat = 2.0

    /// 用一个固定的"最宽样本串"测一次宽度后缓存，确保图片宽度永远不变。
    /// 长度参考：`↓ 999.9 G` (7 字符 + 2 字符 ↓+空格) + `  ` (2 空格) + `CPU 100%` (8 字符) = 19 字符
    private static let referenceLine: String = "↓ 999.9 G  CPU 100%"
    private static var cachedWidth: CGFloat = 0
    private static var cachedFont: NSFont?

    public static func render(line1: String, line2: String) -> NSImage {
        // 用全等宽字体（不只是 monospacedDigit），保证字母 CPU/MEM 和单位 B/K/M/G 位置都不动
        let font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .left
        paragraph.lineSpacing = lineSpacing
        paragraph.lineBreakMode = .byClipping

        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraph,
            .foregroundColor: NSColor.labelColor   // template 模式下这个色不重要
        ]

        let str1 = NSAttributedString(string: line1, attributes: attrs)
        let str2 = NSAttributedString(string: line2, attributes: attrs)

        // 预算最大宽度（按最坏情况计算一次并缓存）
        if cachedFont != font || cachedWidth == 0 {
            let refStr = NSAttributedString(string: referenceLine, attributes: attrs)
            cachedWidth = ceil(refStr.size().width)
            cachedFont = font
        }
        let textWidth = cachedWidth
        let imageWidth = textWidth + horizontalPadding * 2

        let imageSize = NSSize(width: imageWidth, height: height)
        let image = NSImage(size: imageSize)

        image.lockFocus()
        defer { image.unlockFocus() }

        // 上下两行，垂直居中布局
        let lineHeight = font.ascender - font.descender + font.leading
        let totalTextHeight = lineHeight * 2 + lineSpacing
        let topOffset = (height - totalTextHeight) / 2.0

        // line1 在上
        let y1 = height - topOffset - lineHeight
        str1.draw(at: NSPoint(x: horizontalPadding, y: y1))

        // line2 在下
        let y2 = y1 - lineHeight - lineSpacing
        str2.draw(at: NSPoint(x: horizontalPadding, y: y2))

        // 标记为 template 后系统会按当前外观自动反色
        image.isTemplate = true
        return image
    }
}
