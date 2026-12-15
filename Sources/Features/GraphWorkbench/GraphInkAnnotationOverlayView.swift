import SwiftUI
#if canImport(PencilKit) && canImport(UIKit)
import PencilKit
import UIKit
#endif

/// 【职责说明】：承载 2D 概念图解盘手绘墨迹批注叠加层（基于 PencilKit，自动将墨迹在世界坐标与屏幕视口之间无损变换）。
/// 【设计模式】：适配器模式 (UIViewRepresentable Adapter) + 坐标空间桥接。
/// 【设计原则】：遵循单一职责原则(SRP)与里氏替换原则(LSP)，在无硬件 Pencil 或不支持 PencilKit 的环境下提供安全降级。
public struct GraphInkAnnotationOverlayView: View {
    @Environment(\.kataruPalette) private var palette
    private let graphId: UUID?
    private let inkDrawingData: Data?
    private let viewport: ViewportState
    private let isInkInteractive: Bool
    private let brushStyle: GraphInkBrushStyle
    private let brushWidth: CGFloat
    private let clearGeneration: Int
    private let onCommitInkData: (Data?) -> Void

    /// 初始化世界坐标同步的手绘墨迹叠加层。
    ///
    /// 【业务意图】：允许学习者使用 Apple Pencil 或手指在概念图上圈点因果关系、批注公式，且墨迹随画布平移缩放精准锁定在对应卡片位置。
    /// 【边界条件】：`isInkInteractive == false` 时仅以只读渗透层显示已有笔迹，绝不阻挡下层卡片拖拽与点击。
    /// 【副作用说明】：落笔或擦除完毕后回调 `onCommitInkData` 保存至当前 `ConceptGraph.inkDrawingData`。
    public init(
        graphId: UUID?,
        inkDrawingData: Data?,
        viewport: ViewportState,
        isInkInteractive: Bool,
        brushStyle: GraphInkBrushStyle,
        brushWidth: CGFloat,
        clearGeneration: Int,
        onCommitInkData: @escaping (Data?) -> Void
    ) {
        self.graphId = graphId
        self.inkDrawingData = inkDrawingData
        self.viewport = viewport
        self.isInkInteractive = isInkInteractive
        self.brushStyle = brushStyle
        self.brushWidth = brushWidth
        self.clearGeneration = clearGeneration
        self.onCommitInkData = onCommitInkData
    }

    public var body: some View {
        #if canImport(PencilKit) && canImport(UIKit)
        PencilKitWorldSpaceCanvas(
            graphId: graphId,
            inkDrawingData: inkDrawingData,
            viewport: viewport,
            isInkInteractive: isInkInteractive,
            brushStyle: brushStyle,
            brushWidth: brushWidth,
            palette: palette,
            clearGeneration: clearGeneration,
            onCommitInkData: onCommitInkData
        )
        .allowsHitTesting(isInkInteractive)
        #else
        Color.clear
            .allowsHitTesting(false)
        #endif
    }
}

#if canImport(PencilKit) && canImport(UIKit)
/// 【职责说明】：UIKit `PKCanvasView` 的世界坐标投影包装器，维护双向坐标转换状态防死循环回写。
/// 【设计模式】：桥接适配器 (UIViewRepresentable)。
/// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `@MainActor` 界面生命周期契约。
private struct PencilKitWorldSpaceCanvas: UIViewRepresentable {
    let graphId: UUID?
    let inkDrawingData: Data?
    let viewport: ViewportState
    let isInkInteractive: Bool
    let brushStyle: GraphInkBrushStyle
    let brushWidth: CGFloat
    let palette: KataruPalette
    let clearGeneration: Int
    let onCommitInkData: (Data?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCommitInkData: onCommitInkData)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.drawingPolicy = .anyInput
        canvas.isScrollEnabled = false
        canvas.bouncesZoom = false
        canvas.isUserInteractionEnabled = isInkInteractive
        canvas.overrideUserInterfaceStyle = palette.isDark ? .dark : .light
        canvas.tool = buildPKTool()
        canvas.delegate = context.coordinator

        context.coordinator.syncDrawingToCanvas(
            canvas,
            graphId: graphId,
            data: inkDrawingData,
            viewport: viewport,
            clearGeneration: clearGeneration,
            force: true
        )
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        uiView.isUserInteractionEnabled = isInkInteractive
        uiView.overrideUserInterfaceStyle = palette.isDark ? .dark : .light
        uiView.tool = buildPKTool()
        context.coordinator.updateTransformSnapshot(viewport: viewport)
        context.coordinator.onCommitInkData = onCommitInkData

        context.coordinator.syncDrawingToCanvas(
            uiView,
            graphId: graphId,
            data: inkDrawingData,
            viewport: viewport,
            clearGeneration: clearGeneration,
            force: false
        )
    }

    private func buildPKTool() -> PKTool {
        let resolvedUIColor = UIColor(brushStyle.resolvedColor(in: palette))
        let screenAdjustedWidth = max(1.5, brushWidth * CGFloat(min(1.5, max(0.65, viewport.scale))))

        switch brushStyle {
        case .sumiPen, .vermilionPen, .indigoPen:
            return PKInkingTool(.pen, color: resolvedUIColor, width: screenAdjustedWidth)
        case .ochreHighlighter:
            return PKInkingTool(.marker, color: resolvedUIColor.withAlphaComponent(0.45), width: screenAdjustedWidth * 3.4)
        case .eraser:
            return PKEraserTool(.vector)
        }
    }

    /// 【职责说明】：协同 `PKCanvasViewDelegate` 与世界坐标映射缓存的协调器对象。
    /// 【设计模式】：委托协调器 (Delegate Coordinator)。
    /// 【设计原则】：遵循单一职责原则(SRP)与 Swift 6 `@MainActor` 界面生命周期契约。
    @MainActor
    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var onCommitInkData: (Data?) -> Void
        private var isProgrammaticUpdate: Bool = false
        private var currentViewport: ViewportState = ViewportState()
        private var lastGraphId: UUID?
        private var lastClearGeneration: Int = 0
        private var lastSyncedData: Data?
        private var lastViewportHash: Int = 0

        init(onCommitInkData: @escaping (Data?) -> Void) {
            self.onCommitInkData = onCommitInkData
        }

        /// 更新当前视口变换快照以便手绘落笔后准确逆映射至世界坐标。
        ///
        /// 【业务意图】：保证 `PKCanvasViewDelegate` 回调时读取最新缩放与平移矩阵。
        /// 【边界条件】：仅在主线程调用。
        /// 【副作用说明】：更新协调器内部 `currentViewport`。
        func updateTransformSnapshot(viewport: ViewportState) {
            currentViewport = viewport
        }

        /// 将世界坐标系下的序列化墨迹投影至 `PKCanvasView` 当前屏幕视口。
        ///
        /// 【业务意图】：仅在图谱切换、外部撤销/重做、清空或视口缩放平移时重载画布笔迹，避免打断正在落笔的笔锋。
        /// 【边界条件】：使用字节精确比对跳过由自身落笔触发的回流重刷。
        /// 【副作用说明】：修改 `canvas.drawing` 时临时打开 `isProgrammaticUpdate` 守卫防止死循环。
        func syncDrawingToCanvas(
            _ canvas: PKCanvasView,
            graphId: UUID?,
            data: Data?,
            viewport: ViewportState,
            clearGeneration: Int,
            force: Bool
        ) {
            currentViewport = viewport
            let vpHash = viewportHash(viewport)

            if clearGeneration != lastClearGeneration {
                lastClearGeneration = clearGeneration
                isProgrammaticUpdate = true
                canvas.drawing = PKDrawing()
                isProgrammaticUpdate = false
                lastSyncedData = nil
                return
            }

            let needsReload = force
                || (graphId != lastGraphId)
                || (data != lastSyncedData)
                || (vpHash != lastViewportHash)

            guard needsReload else { return }

            lastGraphId = graphId
            lastSyncedData = data
            lastViewportHash = vpHash

            let worldDrawing: PKDrawing
            if let data, !data.isEmpty, let decoded = try? PKDrawing(data: data) {
                worldDrawing = decoded
            } else {
                worldDrawing = PKDrawing()
            }

            let forward = worldToScreenCGAffine(viewport)
            isProgrammaticUpdate = true
            canvas.drawing = worldDrawing.transformed(using: forward)
            isProgrammaticUpdate = false
        }

        /// 响应用户完成笔划绘制或擦除事件，将屏幕墨迹逆变换回世界坐标并持久保存。
        ///
        /// 【业务意图】：实现图谱放大缩小平移后手绘注释依然严丝合缝贴在对应卡片旁侧。
        /// 【边界条件】：程序化同步期间立即跳过，防止循环写回。
        /// 【副作用说明】：更新 `lastSyncedData` 并通知外部 ViewModel 持久化。
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            guard !isProgrammaticUpdate else { return }
            let inverse = screenToWorldCGAffine(currentViewport)
            let worldDrawing = canvasView.drawing.transformed(using: inverse)
            let payload: Data? = worldDrawing.strokes.isEmpty ? nil : worldDrawing.dataRepresentation()
            lastSyncedData = payload
            onCommitInkData(payload)
        }

        private func worldToScreenCGAffine(_ vp: ViewportState) -> CGAffineTransform {
            let s = CGFloat(max(0.05, vp.scale))
            return CGAffineTransform(
                a: s,
                b: 0,
                c: 0,
                d: s,
                tx: CGFloat(vp.translation.x),
                ty: CGFloat(vp.translation.y)
            )
        }

        private func screenToWorldCGAffine(_ vp: ViewportState) -> CGAffineTransform {
            worldToScreenCGAffine(vp).inverted()
        }

        private func viewportHash(_ vp: ViewportState) -> Int {
            var h = Hasher()
            h.combine((vp.scale * 10000).rounded())
            h.combine((vp.translation.x * 10).rounded())
            h.combine((vp.translation.y * 10).rounded())
            return h.finalize()
        }
    }
}
#endif

/// 【职责说明】：激活「手書き墨」手绘模式时在画布上方/侧边滑出的笔刷与清墨工具条。
/// 【设计模式】：工具策略选择器 (Brush Palette Strip)。
/// 【设计原则】：遵循单一职责原则(SRP)与双模式语义配色标准。
public struct GraphInkToolbarStrip: View {
    @Environment(\.kataruPalette) private var palette
    @Binding private var selectedBrush: GraphInkBrushStyle
    @Binding private var brushWidth: CGFloat
    private let hasInkStrokes: Bool
    private let onClearInk: () -> Void
    private let onFinishInkMode: () -> Void

    /// 初始化手绘墨迹工具条。
    ///
    /// 【业务意图】：提供墨色切换、笔锋粗细微调、全清与退出手绘模式控制。
    /// 【边界条件】：无墨迹数据时自动禁用「消去」按钮防止无效操作。
    /// 【副作用说明】：通过绑定更新笔刷风格与线宽，点击清除或完成时触发回调。
    public init(
        selectedBrush: Binding<GraphInkBrushStyle>,
        brushWidth: Binding<CGFloat>,
        hasInkStrokes: Bool,
        onClearInk: @escaping () -> Void,
        onFinishInkMode: @escaping () -> Void
    ) {
        self._selectedBrush = selectedBrush
        self._brushWidth = brushWidth
        self.hasInkStrokes = hasInkStrokes
        self.onClearInk = onClearInk
        self.onFinishInkMode = onFinishInkMode
    }

    public var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KataruSpacing.xs) {
                ForEach(GraphInkBrushStyle.allCases) { style in
                    let isSelected = (selectedBrush == style)
                    let tone = style.resolvedColor(in: palette)

                    Button {
                        withAnimation(KataruMotion.snappySpring) {
                            selectedBrush = style
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: style.symbolName)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(isSelected ? palette.onAccentInk : tone)
                            Text(style.japaneseLabel)
                                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? palette.onAccentInk : palette.inkPrimary)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5.5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? (style == .eraser ? palette.inkSecondary : tone) : palette.sunken)
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(isSelected ? tone : palette.hairline, lineWidth: 0.9)
                                )
                        )
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }

                Divider()
                    .frame(height: 18)

                // 笔触粗细三档调节（細・中・太）
                HStack(spacing: 4) {
                    ForEach([(label: "細", size: CGFloat(2.0)), (label: "中", size: CGFloat(3.4)), (label: "太", size: CGFloat(5.2))], id: \.label) { preset in
                        let isActive = abs(brushWidth - preset.size) < 0.6
                        Button {
                            brushWidth = preset.size
                        } label: {
                            Text(preset.label)
                                .font(.system(size: 10.5, weight: isActive ? .bold : .medium))
                                .foregroundStyle(isActive ? palette.indigo : palette.inkSecondary)
                                .frame(width: 24, height: 24)
                                .background(
                                    Circle()
                                        .fill(isActive ? palette.indigoSoft : palette.sunken)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                if hasInkStrokes {
                    Button(action: onClearInk) {
                        HStack(spacing: 3) {
                            Image(systemName: "trash")
                                .font(.system(size: 10.5, weight: .semibold))
                            Text("全消去")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(palette.crimson)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5.5)
                        .background(Capsule(style: .continuous).fill(palette.crimsonSoft))
                    }
                    .buttonStyle(TactilePressButtonStyle())
                }

                Button(action: onFinishInkMode) {
                    Text("描画完了")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.onAccentInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(Capsule(style: .continuous).fill(palette.vermilion))
                }
                .buttonStyle(TactilePressButtonStyle())
            }
            .padding(.horizontal, KataruSpacing.sm)
            .padding(.vertical, 6)
        }
        .background(
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule(style: .continuous)
                        .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.78 : 0.86))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1.0)
                )
        )
        .shadow(color: palette.shadowColor, radius: 10, x: 0, y: 4)
    }
}
