/// SwiftUI 最小类型存根：仅用于在 Windows Swift 6.1 上对 iOS 源码做
/// 真正的类型检查（不参与 iOS 构建，iOS 上用 Apple 官方 SwiftUI）。
import Foundation

public typealias CGFloat = Double
public struct EdgeInsets { public init(top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat) {} }
public struct CGSize { public var width: CGFloat, height: CGFloat; public init(width: CGFloat, height: CGFloat) { self.width = width; self.height = height } }
public struct CGRect { public var origin: CGPoint, size: CGSize; public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) { origin = CGPoint(x: x, y: y); size = CGSize(width: width, height: height) } }
public struct CGPoint { public var x: CGFloat, y: CGFloat; public init(x: CGFloat, y: CGFloat) { self.x = x; self.y = y } }
public struct StrokeStyle { public init(lineWidth: CGFloat = 1, dash: [CGFloat] = []) {} }
public enum ColorScheme { case light, dark }

public protocol View {}
public protocol ViewModifier {}
public protocol Shape: View {}
public protocol InsettableShape: Shape {}
public struct Material: ShapeStyle {
    public static let ultraThinMaterial = Material()
    public static let thinMaterial = Material()
    public static let regularMaterial = Material()
    public static let thickMaterial = Material()
}
public protocol Gesture {}
public enum CoordinateSpace { case local, global }
public struct DragGesture: Gesture {
    public struct Value {
        public var location: CGPoint
        public var translation: CGSize
    }
    public init(minimumDistance: CGFloat = 10, coordinateSpace: CoordinateSpace = .local) {}
    public func onChanged(_ action: @escaping (Value) -> Void) -> DragGesture { self }
    public func onEnded(_ action: @escaping (Value) -> Void) -> DragGesture { self }
}
public struct AnyShapeStyle {}
public struct Animation {
    public static func easeOut(duration: Double) -> Animation { Animation() }
    public static func easeInOut(duration: Double) -> Animation { Animation() }
    public static let linear = Animation()
    public static let `default` = Animation()
    public func repeatForever(autoreverses: Bool) -> Animation { self }
}
public struct AnyTransition {
    public static let opacity = AnyTransition()
    public func animation(_ animation: Animation) -> AnyTransition { self }
}
public protocol ShapeStyle {}
public protocol ButtonStyle {}
public protocol ListStyle {}
public protocol PickerStyle {}
public protocol TextFieldStyle {}
public protocol TabViewStyle {}

public struct Color: ShapeStyle, View {
    public init(red: Double, green: Double, blue: Double, opacity: Double = 1) {}
    public init(white: Double, opacity: Double = 1) {}
    public init(_ name: String) {}
    public func opacity(_ o: Double) -> Color { self }
    public var cgColor: Any { Any.self }
    public static let black = Color(white: 0)
    public static let white = Color(white: 1)
    public static let clear = Color(white: 0, opacity: 0)
    public static let red = Color(red: 1, green: 0, blue: 0)
    public static let green = Color(red: 0, green: 1, blue: 0)
    public static let yellow = Color(red: 1, green: 1, blue: 0)
    public static let orange = Color(red: 1, green: 0.5, blue: 0)
    public static let purple = Color(red: 0.5, green: 0, blue: 0.5)
    public static let gray = Color(white: 0.5)
    public static let primary = Color(white: 1)
    public static let secondary = Color(white: 0.6)
}
public struct LinearGradient: ShapeStyle, View {
    public init(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) {}
}
public struct RadialGradient: ShapeStyle, View {
    public init(colors: [Color], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) {}
}
public struct UnitPoint {
    public var x: CGFloat, y: CGFloat
    public init() { x = 0; y = 0 }
    public init(x: CGFloat, y: CGFloat) { self.x = x; self.y = y }
    public static let top = UnitPoint(), topLeading = UnitPoint(), topTrailing = UnitPoint()
    public static let center = UnitPoint(), leading = UnitPoint(), trailing = UnitPoint()
    public static let bottom = UnitPoint(), bottomLeading = UnitPoint(), bottomTrailing = UnitPoint()
}

public struct Font {
    public enum Design { case `default`, rounded, monospaced }
    public enum Weight { case regular, medium, semibold, bold }
    public static func system(size: CGFloat, weight: Weight = .regular, design: Design = .default) -> Font { Font() }
    public static let largeTitle = Font(), title = Font(), title2 = Font(), headline = Font()
    public static let body = Font(), subheadline = Font(), footnote = Font(), caption = Font(), caption2 = Font()
    public func bold() -> Font { self }
    public func weight(_ w: Weight) -> Font { self }
}
public struct Label: View { public init(_ title: String, systemImage: String) {} }
public struct Image: View {
    public init(systemName: String) {}
    public init(uiImage: Any) {}
    public func resizable() -> Image { self }
    public func interpolation(_ i: Image.Interpolation) -> Image { self }
    public enum Interpolation { case none, low, medium, high }
}
public struct Text: View {
    public init(_ s: String) {}
    public func bold() -> Text { self }
    public func weight(_ w: Font.Weight) -> Text { self }
}
public struct EmptyView2: View { public init() {} }

public struct HStack<Content: View>: View {
    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
}
public struct VStack<Content: View>: View {
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
}
public struct ZStack<Content: View>: View {
    public init(alignment: Alignment = .center, @ViewBuilder content: () -> Content) {}
}
public struct LazyVGrid<Content: View>: View {
    public init(columns: [GridItem], alignment: Alignment = .center, spacing: CGFloat = 0, @ViewBuilder content: () -> Content) {}
}
public struct LazyVStack<Content: View>: View {
    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
}
public struct GridItem {
    public init(_ size: GridItem.Size = .flexible(), spacing: CGFloat? = nil) {}
    public enum Size { case flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity), fixed(CGFloat), adaptive(minimum: CGFloat, maximum: CGFloat = .infinity) }
    public static func flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity) -> GridItem { GridItem() }
}
public struct ForEach<Data, ID, Content: View>: View where Data: RandomAccessCollection, ID: Hashable {
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: @escaping @MainActor (Data.Element) -> Content) {}
    public init(_ data: Data, @ViewBuilder content: @escaping @MainActor (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID {}
}
public struct ScrollView<Content: View>: View {
    public init(_ axes: Axis = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> Content) {}
}
public enum Edge {
    public struct Set: OptionSet {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let top = Set(rawValue: 1), leading = Set(rawValue: 2), bottom = Set(rawValue: 4), trailing = Set(rawValue: 8)
        public static let horizontal: Set = [.leading, .trailing]
        public static let vertical: Set = [.top, .bottom]
        public static let all: Set = [.top, .leading, .bottom, .trailing]
    }
}

public struct Axis: OptionSet {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let vertical = Axis(rawValue: 1), horizontal = Axis(rawValue: 2)
}
public struct List<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {}
}
public struct Form<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {}
}
public struct Section<Header, Footer, Content: View>: View {
    public init(@ViewBuilder content: () -> Content) where Header == EmptyView, Footer == EmptyView {}
    public init(_ title: String, @ViewBuilder content: () -> Content) where Header == EmptyView, Footer == EmptyView {}
    public init(_ title: String, @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) where Header == EmptyView {}
    public init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) where Header == EmptyView {}
    public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header) where Footer == EmptyView {}
    public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header, @ViewBuilder footer: () -> Footer) {}
}
public struct NavigationStack<Content: View>: View {
    public init(@ViewBuilder root: () -> Content) {}
}
public struct TabView<Content: View>: View {
    public init(selection: Binding<Int>? = nil, @ViewBuilder content: () -> Content) {}
}
public struct Button<Label: View>: View {
    public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) {}
    public init(_ title: String, action: @escaping @MainActor () -> Void) where Label == Text {}
}
public struct Slider: View {
    public init(value: Binding<Double>, in range: ClosedRange<Double> = 0...1) {}
}
public struct TextField: View {
    public init(_ title: String, text: Binding<String>) {}
}
public struct Toggle<Label: View>: View {
    public init(_ title: String, isOn: Binding<Bool>) where Label == Text {}
}
public struct Picker<Label, Content: View>: View {
    public init(_ title: String, selection: Binding<String>, @ViewBuilder content: () -> Content) where Label == Text {}
}
public struct ProgressView<Label: View>: View {
    public init() where Label == EmptyView {}
    public init(_ title: String) where Label == Text {}
}
public struct Divider: View { public init() {} }
public struct Spacer: View { public init(minLength: CGFloat? = nil) {} }
public struct Group<Content: View>: View { public init(@ViewBuilder content: () -> Content) {} }
public struct GeometryReader<Content: View>: View { public init(@ViewBuilder content: @escaping @MainActor (GeometryProxy) -> Content) {} }
public struct GeometryProxy { public var size: CGSize { CGSize(width: 0, height: 0) } }
public struct Canvas<Content: View>: View {
    public init(@ViewBuilder content: @escaping @MainActor (Any, CGSize) -> Void) {}
}
public struct Capsule: InsettableShape { public init() {} }
public struct Circle: InsettableShape { public init() {} }
public struct Rectangle: Shape { public init() {} }
public struct RoundedRectangle: InsettableShape {
    public init(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) {}
}
public enum RoundedCornerStyle { case circular, continuous }
public enum TextAlignment { case leading, center, trailing }
public enum ContentMode { case fit, fill }
public enum Visibility { case automatic, visible, hidden }
public enum VerticalAlignment { case top, center, bottom, firstTextBaseline }
public enum HorizontalAlignment { case leading, center, trailing }
public struct Alignment {
    public static let center = Alignment(), topLeading = Alignment(), bottomLeading = Alignment(), topTrailing = Alignment()
    public static let leading = Alignment(), trailing = Alignment(), top = Alignment(), bottom = Alignment()
}
public struct SubmitLabel { public static let search = SubmitLabel() }
public struct NavigationBarTitleDisplayMode { public static let inline = NavigationBarTitleDisplayMode() }
public struct ToolbarItemPlacement {
    public init() {}
    public static let topBarTrailing = ToolbarItemPlacement(), topBarLeading = ToolbarItemPlacement()
}
public struct ToolbarItem<Content: View>: View {
    public init(placement: ToolbarItemPlacement = ToolbarItemPlacement(), @ViewBuilder content: () -> Content) {}
}
public struct ActionSheet {}
public struct UIHostingController {}

@propertyWrapper public struct State<Value> {
    private final class Box { var value: Value; init(_ v: Value) { value = v } }
    private let box: Box
    public var wrappedValue: Value {
        get { box.value }
        nonmutating set { box.value = newValue }
    }
    public init(wrappedValue: Value) { box = Box(wrappedValue) }
    public init(initialValue: Value) { box = Box(initialValue) }
    public var projectedValue: Binding<Value> { Binding() }
}
@propertyWrapper public struct StateObject<ObjectType: ObservableObject> {
    public var wrappedValue: ObjectType
    public init(wrappedValue: ObjectType) { self.wrappedValue = wrappedValue }
    @dynamicMemberLookup public struct Wrapper {
        public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, Subject>) -> Binding<Subject> { Binding() }
    }
    public var projectedValue: Wrapper { Wrapper() }
}
@propertyWrapper public struct ObservedObject<ObjectType: ObservableObject> {
    public var wrappedValue: ObjectType
    public init(wrappedValue: ObjectType) { self.wrappedValue = wrappedValue }
    @dynamicMemberLookup public struct Wrapper {
        public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, Subject>) -> Binding<Subject> { Binding() }
    }
    public var projectedValue: Wrapper { Wrapper() }
}
@propertyWrapper public struct EnvironmentObject<ObjectType: ObservableObject> {
    public var wrappedValue: ObjectType { get { fatalError() } }
    public init() {}
}
@propertyWrapper @dynamicMemberLookup public struct Binding<Value> {
    public var wrappedValue: Value {
        get { fatalError() }
        nonmutating set {}
    }
    public init() {}
    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) {}
    public static func constant(_ value: Value) -> Binding<Value> { Binding() }
    public subscript<Subject>(dynamicMember keyPath: WritableKeyPath<Value, Subject>) -> Binding<Subject> { Binding<Subject>() }
}
@propertyWrapper public struct Environment<Value> {
    public var wrappedValue: Value { fatalError() }
    public init(_ keyPath: KeyPath<EnvironmentValues, Value>) {}
}
public protocol ObservableObject: AnyObject {}
@propertyWrapper public struct Published<Value> {
    public var wrappedValue: Value
    public init(wrappedValue: Value) { self.wrappedValue = wrappedValue }
    public var projectedValue: Binding<Value> { Binding() }
}

public struct DismissAction { public func callAsFunction() {} }
public extension EnvironmentValues {
    var dismiss: DismissAction { DismissAction() }
}
public struct EnvironmentValues {}
public enum EnvironmentKeys {
    static let dismiss = \EnvironmentValues.dismiss
}

public struct TupleView<T>: View { public let value: T; public init(_ value: T) { self.value = value } }
public struct _EitherView<A: View, B: View>: View { public init(_ a: A) {}; public init(_ b: B) {} }
public struct _OptionalView<A: View>: View { public init(_ a: A?) {} }
public struct _ArrayView<A: View>: View { public init(_ a: [A]) {} }

@resultBuilder public struct ViewBuilder {
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<C0: View>(_ c0: C0) -> C0 { c0 }
    public static func buildBlock<C0: View, C1: View>(_ c0: C0, _ c1: C1) -> TupleView<(C0, C1)> { TupleView((c0, c1)) }
    public static func buildBlock<C0: View, C1: View, C2: View>(_ c0: C0, _ c1: C1, _ c2: C2) -> TupleView<(C0, C1, C2)> { TupleView((c0, c1, c2)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> TupleView<(C0, C1, C2, C3)> { TupleView((c0, c1, c2, c3)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> TupleView<(C0, C1, C2, C3, C4)> { TupleView((c0, c1, c2, c3, c4)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5) -> TupleView<(C0, C1, C2, C3, C4, C5)> { TupleView((c0, c1, c2, c3, c4, c5)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6) -> TupleView<(C0, C1, C2, C3, C4, C5, C6)> { TupleView((c0, c1, c2, c3, c4, c5, c6)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7) -> TupleView<(C0, C1, C2, C3, C4, C5, C6, C7)> { TupleView((c0, c1, c2, c3, c4, c5, c6, c7)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View, C8: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8) -> TupleView<(C0, C1, C2, C3, C4, C5, C6, C7, C8)> { TupleView((c0, c1, c2, c3, c4, c5, c6, c7, c8)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View, C8: View, C9: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8, _ c9: C9) -> TupleView<(C0, C1, C2, C3, C4, C5, C6, C7, C8, C9)> { TupleView((c0, c1, c2, c3, c4, c5, c6, c7, c8, c9)) }
    public static func buildOptional<C: View>(_ c: C?) -> _OptionalView<C> { _OptionalView(c) }
    public static func buildEither<True: View, False: View>(first: True) -> _EitherView<True, False> { _EitherView(first) }
    public static func buildEither<True: View, False: View>(second: False) -> _EitherView<True, False> { _EitherView(second) }
    public static func buildArray<C: View>(_ c: [C]) -> _ArrayView<C> { _ArrayView(c) }
}

public struct EmptyView: View { public init() {} }
public func withAnimation<Result>(_ animation: Animation? = .default, _ body: () throws -> Result) rethrows -> Result { try body() }

public protocol Scene {}
public struct WindowGroup<Content: View>: Scene { public init(@ViewBuilder content: () -> Content) {} }
@MainActor public protocol App {
    associatedtype Body2: Scene
    var body: Body2 { get }
}
public extension App {
    static func main() {}
}
public struct ScenePhase {}

public extension View {
    func padding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> some View { self }
    func padding(_ length: CGFloat) -> some View { self }
    func padding(_ insets: EdgeInsets) -> some View { self }
    func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> some View { self }
    func frame(maxWidth: CGFloat? = nil, maxHeight: CGFloat? = nil, minHeight: CGFloat = 0, alignment: Alignment = .center) -> some View { self }
    func background(_ style: some ShapeStyle, in shape: some Shape = Capsule()) -> some View { self }
    func background(_ color: Color, in shape: some Shape = Capsule()) -> some View { self }
    func background(_ view: some View) -> some View { self }
    func background(_ material: Material) -> some View { self }
    func background(_ material: Material, in shape: some Shape = Capsule()) -> some View { self }
    func overlay(_ style: some ShapeStyle, in shape: some Shape = Capsule()) -> some View { self }
    func overlay(_ color: Color, in shape: some Shape = Capsule()) -> some View { self }
    func overlay(_ view: some View) -> some View { self }
    func clipShape(_ shape: some Shape) -> some View { self }
    func clipped(antialiased: Bool = false) -> some View { self }
    func border(_ style: some ShapeStyle, width: CGFloat = 1) -> some View { self }
    func stroke(_ style: some ShapeStyle, lineWidth: CGFloat = 1) -> some View { self }
    func strokeBorder(_ style: some ShapeStyle, lineWidth: CGFloat = 1) -> some View { self }
    func fill(_ style: some ShapeStyle) -> some View { self }
    func cornerRadius(_ r: CGFloat, style: RoundedCornerStyle = .continuous) -> some View { self }
    func foregroundStyle(_ style: some ShapeStyle) -> some View { self }
    func foregroundStyle(_ color: Color) -> some View { self }
    func foregroundStyle(_ c1: some ShapeStyle, _ c2: some ShapeStyle) -> some View { self }
    func font(_ f: Font?) -> some View { self }
    func opacity(_ o: Double) -> some View { self }
    func lineLimit(_ n: Int?) -> some View { self }
    func minimumScaleFactor(_ f: CGFloat) -> some View { self }
    func gesture(_ g: some Gesture) -> some View { self }
    func multilineTextAlignment(_ a: TextAlignment) -> some View { self }
    func shadow(color: Color = .black.opacity(0.2), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    func scaleEffect(_ s: CGFloat, anchor: UnitPoint = .center) -> some View { self }
    func blur(radius: CGFloat) -> some View { self }
    func aspectRatio(_ ratio: CGFloat? = nil, contentMode: ContentMode) -> some View { self }
    func ignoresSafeArea() -> some View { self }
    func zIndex(_ z: Double) -> some View { self }
    func contentShape(_ shape: some Shape) -> some View { self }
    func buttonStyle(_ s: some ButtonStyle) -> some View { self }
    func listStyle(_ s: some ListStyle) -> some View { self }
    func pickerStyle(_ s: some PickerStyle) -> some View { self }
    func textFieldStyle(_ s: some TextFieldStyle) -> some View { self }
    func tabViewStyle(_ s: some TabViewStyle) -> some View { self }
    func scrollContentBackground(_ visibility: Visibility) -> some View { self }
    func submitLabel(_ l: SubmitLabel) -> some View { self }
    func onSubmit(_ action: @escaping @MainActor () -> Void) -> some View { self }
    func navigationTitle(_ t: String) -> some View { self }
    func navigationBarTitleDisplayMode(_ m: NavigationBarTitleDisplayMode) -> some View { self }
    func navigationDestination(isPresented: Binding<Bool>, @ViewBuilder destination: () -> some View) -> some View { self }
    func sheet(isPresented: Binding<Bool>, @ViewBuilder content: () -> some View) -> some View { self }
    func sheet<Item: Identifiable>(item: Binding<Item?>, @ViewBuilder content: @escaping @MainActor (Item) -> some View) -> some View { self }
    func fullScreenCover(isPresented: Binding<Bool>, @ViewBuilder content: () -> some View) -> some View { self }
    func task(priority: Any? = nil, _ operation: @escaping @MainActor () async -> Void) -> some View { self }
    func task<ID: Equatable>(id value: ID, _ operation: @escaping @MainActor () async -> Void) -> some View { self }
    func onChange<V: Equatable>(of value: V, perform action: @escaping @MainActor (V) -> Void) -> some View { self }
    func animation(_ animation: Animation?, value: some Equatable) -> some View { self }
    func transition(_ t: AnyTransition) -> some View { self }
    func tint(_ c: Color?) -> some View { self }
    func disabled(_ d: Bool) -> some View { self }
    func tag<V: Hashable>(_ t: V) -> some View { self }
    func environmentObject(_ o: some ObservableObject) -> some View { self }
    func preferredColorScheme(_ s: ColorScheme?) -> some View { self }
    func listRowBackground(_ v: Any?) -> some View { self }
    func listRowInsets(_ i: EdgeInsets?) -> some View { self }
    func listRowSeparator(_ s: Visibility) -> some View { self }
    func toolbar(@ViewBuilder content: () -> some View) -> some View { self }
    func saturation(_ s: Double) -> some View { self }
    func onTapGesture(count: Int = 1, perform action: @escaping @MainActor () -> Void) -> some View { self }
    func onDisappear(perform action: (() -> Void)? = nil) -> some View { self }
    func onAppear(perform action: (() -> Void)? = nil) -> some View { self }
    func allowsHitTesting(_ enabled: Bool) -> some View { self }
    func scaledToFit() -> some View { self }
    func scaledToFill() -> some View { self }
    func accessibilityLabel(_ s: String) -> some View { self }
    func accessibilityIdentifier(_ s: String) -> some View { self }
    func accessibilityValue(_ s: String) -> some View { self }
    func accessibilityHint(_ s: String) -> some View { self }
    func labelsHidden() -> some View { self }
}
public extension Shape {
    func fill(_ style: some ShapeStyle) -> some View { self }
    func fill(_ color: Color) -> some View { self }
    func stroke(style: StrokeStyle) -> some View { self }
    func stroke(_ style: some ShapeStyle, lineWidth: CGFloat = 1) -> some View { self }
    func strokeBorder(_ style: some ShapeStyle, lineWidth: CGFloat = 1) -> some View { self }
    func inset(by amount: CGFloat) -> Self { self }
}
public extension List {
    // marker
}
public extension View {
    // marker
}

// Styles
public struct PlainButtonStyle: ButtonStyle { public init() {} }
public struct BorderlessButtonStyle: ButtonStyle { public init() {} }
public struct PlainListStyle: ListStyle { public init() {} }
public struct InsetGroupedListStyle: ListStyle { public init() {} }
public struct SegmentedPickerStyle: PickerStyle { public init() {} }
public struct PlainTextFieldStyle: TextFieldStyle { public init() {} }
public struct PageTabViewStyle: TabViewStyle {
    public enum IndexDisplayMode { case automatic, always, never }
    public init(indexDisplayMode: IndexDisplayMode = .automatic) {}
}
public struct AutomaticTabViewStyle: TabViewStyle { public init() {} }
public struct DefaultTextAlignment {}
public struct Horizontal {}

public struct NavigationLink<Label: View, Destination: View>: View {
    public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {}
    public init(_ title: String, @ViewBuilder destination: () -> Destination) where Label == Text {}
}
