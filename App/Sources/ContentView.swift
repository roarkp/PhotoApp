import SwiftUI
import TetherKit

struct ContentView: View {
	@EnvironmentObject var session: SessionController
	@State private var isConnected: Bool = false
	@State private var showingSettings: Bool = false
	@State private var currentIndex: Int = 0
	@Namespace private var ns

	var body: some View {
		VStack(spacing: 0) {
			if session.entries.isEmpty {
				ConnectView()
			} else {
				PreviewPager(entries: session.entries, currentIndex: $currentIndex)
				.overlay(alignment: .topLeading) {
					StatusBadge(state: session.state)
						.padding(8)
				}
				.overlay(alignment: .bottom) {
					ThumbStrip(entries: session.entries, currentIndex: $currentIndex)
						.padding(.bottom, 8)
				}
			}
		}
		.onChange(of: session.entries) { _ in currentIndex = 0 }
		.animation(.default, value: session.entries.count)
		navigationBar()
	}

	@ViewBuilder
	func navigationBar() -> some View {
		HStack {
			Spacer()
			Button {
				showingSettings = true
			} label: {
				Image(systemName: "gear")
			}
		}
		.padding()
		.sheet(isPresented: $showingSettings) {
			SettingsSheet()
				.presentationDetents([.medium])
		}
	}
}

struct ConnectView: View {
	@EnvironmentObject var session: SessionController
	@State private var host: String = "mock"
	@State private var portText: String = "0"
	@State private var connecting: Bool = false

	var body: some View {
		VStack(spacing: 16) {
			Text("Tether Preview")
				.font(.largeTitle.weight(.semibold))
			TextField("Host or 'mock'", text: $host)
				.textFieldStyle(.roundedBorder)
				.keyboardType(.URL)
			TextField("Port", text: $portText)
				.textFieldStyle(.roundedBorder)
				.keyboardType(.numberPad)
			Button {
				Task { await connect() }
			} label: {
				if connecting { ProgressView() } else { Text("Connect") }
			}
			.buttonStyle(.borderedProminent)
			.opacity(connecting ? 0.7 : 1)
		}
		.padding(24)
	}

	func connect() async {
		connecting = true
		defer { connecting = false }
		if host == "mock" {
			await session.connect(host: host, port: 0)
		} else {
			let port = Int(portText) ?? 80
			await session.connect(host: host, port: port)
		}
	}
}

struct StatusBadge: View {
	let state: SessionController.SessionState
	var body: some View {
		Group {
			switch state {
			case .idle: Label("Disconnected", systemImage: "wifi.slash")
			case .connecting: Label("Connecting…", systemImage: "wifi")
			case .connected: Label("Connected", systemImage: "wifi")
			case .reconnecting: Label("Reconnecting…", systemImage: "wifi.exclamationmark")
			case .error(let msg): Label(msg, systemImage: "exclamationmark.triangle")
			}
		}
		.font(.caption.bold())
		.padding(6)
		.background(.ultraThinMaterial, in: Capsule())
	}
}

struct PreviewPager: View {
	let entries: [PreviewCache.Entry]
	@Binding var currentIndex: Int

	var body: some View {
		TabView(selection: $currentIndex) {
			ForEach(Array(entries.enumerated()), id: \.offset) { idx, entry in
				PreviewImage(data: entry.jpegData)
					.tag(idx)
			}
		}
		.tabViewStyle(.page(indexDisplayMode: .never))
	}
}

struct PreviewImage: View {
	let data: Data
	@State private var uiImage: UIImage? = nil
	@State private var isNew: Bool = true
	@State private var scale: CGFloat = 1.0
	@State private var lastScale: CGFloat = 1.0
	@State private var offset: CGSize = .zero
	@State private var lastOffset: CGSize = .zero

	var body: some View {
		GeometryReader { proxy in
			ZStack(alignment: .topTrailing) {
				if let img = uiImage {
					Image(uiImage: img)
						.resizable()
						.scaledToFit()
						.scaleEffect(scale)
						.offset(offset)
						.gesture(magnify)
						.gesture(pan)
						.animation(.interactiveSpring(), value: scale)
						.animation(.interactiveSpring(), value: offset)
				} else {
					ProgressView()
				}
				if isNew {
					Text("New")
						.font(.caption2.weight(.semibold))
						.padding(6)
						.background(.ultraThinMaterial, in: Capsule())
						.padding(8)
						.transition(.opacity)
				}
			}
		}
		.onAppear(perform: decode)
	}

	var magnify: some Gesture {
		MagnificationGesture()
			.onChanged { value in
				let delta = value / lastScale
				scale = clampScale(scale * delta)
				lastScale = value
			}
			.onEnded { _ in
				lastScale = 1.0
				if scale < 1.0 { withAnimation(.spring()) { scale = 1.0; offset = .zero } }
				if scale > 4.0 { withAnimation(.spring()) { scale = 4.0 } }
			}
	}

	var pan: some Gesture {
		DragGesture(minimumDistance: 3, coordinateSpace: .local)
			.onChanged { value in
				guard scale > 1.0 else { return }
				let translation = value.translation
				offset = CGSize(width: lastOffset.width + translation.width, height: lastOffset.height + translation.height)
			}
			.onEnded { _ in
				lastOffset = offset
			}
	}

	func clampScale(_ s: CGFloat) -> CGFloat { min(max(0.7, s), 4.0) }

	func decode() {
		DispatchQueue.global(qos: .userInitiated).async {
			let img = UIImage(data: data)
			DispatchQueue.main.async {
				withAnimation(.easeOut(duration: 0.3)) { self.uiImage = img; self.isNew = false }
			}
		}
	}
}

struct ThumbStrip: View {
	let entries: [PreviewCache.Entry]
	@Binding var currentIndex: Int

	var body: some View {
		ScrollView(.horizontal, showsIndicators: false) {
			HStack(spacing: 8) {
				ForEach(Array(entries.enumerated()), id: \.offset) { idx, entry in
					Button {
						currentIndex = idx
					} label: {
						ThumbImage(data: entry.jpegData)
							.overlay(
								RoundedRectangle(cornerRadius: 6)
									.stroke(idx == currentIndex ? Color.accentColor : .clear, lineWidth: 3)
							)
					}
					.buttonStyle(.plain)
				}
			}
			.padding(.horizontal, 8)
		}
		.frame(height: 88)
		.background(.ultraThinMaterial)
	}
}

struct ThumbImage: View {
	let data: Data
	@State private var img: UIImage? = nil
	var body: some View {
		ZStack {
			if let img { Image(uiImage: img).resizable().scaledToFill() } else { Color.secondary.opacity(0.2) }
		}
		.frame(width: 72, height: 72)
		.clipped()
		.cornerRadius(6)
		.onAppear { if img == nil { DispatchQueue.global().async { let im = UIImage(data: data); DispatchQueue.main.async { img = im } } } }
	}
}

struct SettingsSheet: View {
	@EnvironmentObject var session: SessionController
	@Environment(\.dismiss) var dismiss
	@State private var cacheLimitItems: Double = 400

	var body: some View {
		NavigationStack {
			Form {
				Section("Session") {
					Button("Clear Previews") { session.clearSession() }
				}
			}
			.toolbar {
				ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
			}
		}
	}
}