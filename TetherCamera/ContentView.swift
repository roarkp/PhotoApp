import SwiftUI
import TetherKit

struct ContentView: View {
    @EnvironmentObject var cameraSession: CameraSession
    @State private var showingConnectionSheet = false
    @State private var currentPreviewIndex = 0
    
    var body: some View {
        NavigationView {
            Group {
                if cameraSession.previews.isEmpty {
                    EmptyStateView()
                } else {
                    PreviewView(previews: cameraSession.previews, currentIndex: $currentPreviewIndex)
                }
            }
            .navigationTitle("Tether Camera")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    connectionStatusView
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Connect") {
                        showingConnectionSheet = true
                    }
                }
            }
            .sheet(isPresented: $showingConnectionSheet) {
                ConnectionView()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    @ViewBuilder
    private var connectionStatusView: some View {
        switch cameraSession.connectionState {
        case .disconnected:
            Label("Disconnected", systemImage: "wifi.slash")
                .foregroundColor(.red)
        case .connecting:
            Label("Connecting", systemImage: "wifi")
                .foregroundColor(.orange)
        case .connected:
            Label("Connected", systemImage: "wifi")
                .foregroundColor(.green)
        case .reconnecting:
            Label("Reconnecting", systemImage: "wifi.exclamationmark")
                .foregroundColor(.orange)
        case .error(let message):
            Label("Error", systemImage: "exclamationmark.triangle")
                .foregroundColor(.red)
        }
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Camera Connected")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Connect to a Wi-Fi enabled camera to see live previews")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

struct PreviewView: View {
    let previews: [CameraPreview]
    @Binding var currentIndex: Int
    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastScale: CGFloat = 1.0
    @State private var lastOffset: CGSize = .zero
    
    var body: some View {
        VStack(spacing: 0) {
            // Main preview
            TabView(selection: $currentIndex) {
                ForEach(Array(previews.enumerated()), id: \.element.id) { index, preview in
                    PreviewImageView(preview: preview)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .overlay(alignment: .topLeading) {
                if currentIndex < previews.count {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Shot #\(previews[currentIndex].captureIndex)")
                            .font(.caption)
                            .fontWeight(.semibold)
                        Text(previews[currentIndex].timestamp, style: .time)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .padding()
                }
            }
            
            // Thumbnail strip
            if previews.count > 1 {
                ThumbnailStripView(previews: previews, currentIndex: $currentIndex)
            }
        }
        .onChange(of: previews.count) { _ in
            // Auto-select newest preview
            currentIndex = 0
        }
    }
}

struct PreviewImageView: View {
    let preview: CameraPreview
    @State private var image: UIImage?
    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastScale: CGFloat = 1.0
    @State private var lastOffset: CGSize = .zero
    @State private var showNewBadge = true
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if let image = image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(scale)
                        .offset(offset)
                        .gesture(magnificationGesture)
                        .gesture(dragGesture)
                        .clipped()
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                
                if showNewBadge {
                    VStack {
                        HStack {
                            Spacer()
                            Text("NEW")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.red)
                                .foregroundColor(.white)
                                .clipShape(Capsule())
                                .padding()
                        }
                        Spacer()
                    }
                    .transition(.opacity)
                }
            }
        }
        .onAppear {
            loadImage()
            // Hide "NEW" badge after 3 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation(.easeOut(duration: 0.5)) {
                    showNewBadge = false
                }
            }
        }
    }
    
    private var magnificationGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                let delta = value / lastScale
                scale = clampScale(scale * delta)
                lastScale = value
            }
            .onEnded { _ in
                lastScale = 1.0
                withAnimation(.spring()) {
                    if scale < 1.0 {
                        scale = 1.0
                        offset = .zero
                    } else if scale > 4.0 {
                        scale = 4.0
                    }
                }
            }
    }
    
    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard scale > 1.0 else { return }
                offset = CGSize(
                    width: lastOffset.width + value.translation.width,
                    height: lastOffset.height + value.translation.height
                )
            }
            .onEnded { _ in
                lastOffset = offset
            }
    }
    
    private func clampScale(_ newScale: CGFloat) -> CGFloat {
        min(max(0.5, newScale), 4.0)
    }
    
    private func loadImage() {
        DispatchQueue.global(qos: .userInitiated).async {
            let loadedImage = UIImage(data: preview.jpegData)
            DispatchQueue.main.async {
                self.image = loadedImage
            }
        }
    }
}

struct ThumbnailStripView: View {
    let previews: [CameraPreview]
    @Binding var currentIndex: Int
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(previews.enumerated()), id: \.element.id) { index, preview in
                    ThumbnailView(preview: preview, isSelected: index == currentIndex)
                        .onTapGesture {
                            currentIndex = index
                        }
                }
            }
            .padding(.horizontal)
        }
        .frame(height: 80)
        .background(.ultraThinMaterial)
    }
}

struct ThumbnailView: View {
    let preview: CameraPreview
    let isSelected: Bool
    @State private var thumbnailImage: UIImage?
    
    var body: some View {
        ZStack {
            if let image = thumbnailImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 60, height: 60)
                    .clipped()
                    .cornerRadius(8)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 60, height: 60)
                ProgressView()
                    .scaleEffect(0.5)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
        )
        .onAppear {
            loadThumbnail()
        }
    }
    
    private func loadThumbnail() {
        DispatchQueue.global(qos: .utility).async {
            let image = UIImage(data: preview.jpegData)
            DispatchQueue.main.async {
                self.thumbnailImage = image
            }
        }
    }
}

struct ConnectionView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var cameraSession: CameraSession
    @State private var selectedConnectionType: ConnectionType = .mock
    @State private var ipAddress = ""
    @State private var port = "80"
    
    enum ConnectionType: CaseIterable {
        case mock
        case manual
        
        var title: String {
            switch self {
            case .mock: return "Mock Camera (Simulator)"
            case .manual: return "Manual IP Address"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Connection Type") {
                    Picker("Type", selection: $selectedConnectionType) {
                        ForEach(ConnectionType.allCases, id: \.self) { type in
                            Text(type.title).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                if selectedConnectionType == .manual {
                    Section("Camera Settings") {
                        TextField("IP Address", text: $ipAddress)
                            .keyboardType(.numbersAndPunctuation)
                        TextField("Port", text: $port)
                            .keyboardType(.numberPad)
                    }
                }
                
                Section {
                    Button("Connect") {
                        connectToCamera()
                    }
                    .disabled(selectedConnectionType == .manual && (ipAddress.isEmpty || port.isEmpty))
                }
            }
            .navigationTitle("Connect Camera")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func connectToCamera() {
        Task {
            switch selectedConnectionType {
            case .mock:
                await cameraSession.connectToMockCamera()
            case .manual:
                if let portInt = Int(port) {
                    await cameraSession.connectToCamera(host: ipAddress, port: portInt)
                }
            }
            dismiss()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(CameraSession())
}