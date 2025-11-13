//
//  ContentView.swift
//  NoiseAlert Watch App
//
//  Created by Andrei Balasanov on 10/11/2025.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var audioMonitor = AudioMonitor()
    @State private var showSettings = false
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some View {
        TabView {
            MonitorView(audioMonitor: audioMonitor)
            SettingsView(audioMonitor: audioMonitor)
        }
        .tabViewStyle(.page)
        .onChange(of: scenePhase) { oldPhase, newPhase in
            switch newPhase {
            case .active:
                // Start monitoring when app becomes active
                if !audioMonitor.isMonitoring {
                    audioMonitor.startMonitoring()
                }
            case .inactive, .background:
                // Stop monitoring when app goes to background
                audioMonitor.stopMonitoring()
            @unknown default:
                break
            }
        }
        .onAppear {
            // Start monitoring when view appears
            audioMonitor.startMonitoring()
        }
        .onDisappear {
            // Stop monitoring when view disappears
            audioMonitor.stopMonitoring()
        }
    }
}

struct MonitorView: View {
    @ObservedObject var audioMonitor: AudioMonitor
    
    var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
    
    var alertColor: Color {
        if audioMonitor.currentDecibels >= audioMonitor.criticalThreshold {
            return .red
        } else if audioMonitor.currentDecibels >= audioMonitor.warningThreshold {
            return .yellow
        } else {
            return .green
        }
    }
    
    var body: some View {
        VStack(spacing: 8) {
            // Simulator indicator
            if isSimulator {
                HStack(spacing: 4) {
                    Image(systemName: "waveform.badge.magnifyingglass")
                        .font(.system(size: 8))
                    Text("Test Data")
                        .font(.system(size: 9))
                }
                .foregroundColor(.orange)
            }
            
            // Current dB Display
            VStack(spacing: 2) {
                Text("Sound Level")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(String(format: "%.0f", audioMonitor.currentDecibels))
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .foregroundColor(alertColor)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    
                    Text("dB")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.secondary)
                        .offset(y: -8)
                }
                
                // Sound level bar (similar to Apple Watch Hearing app)
                SoundLevelBar(
                    currentDecibels: audioMonitor.currentDecibels,
                    warningThreshold: audioMonitor.warningThreshold,
                    criticalThreshold: audioMonitor.criticalThreshold
                )
                .padding(.top, 4)
            }
            
            // Oscilloscope View
            OscilloscopeView(history: audioMonitor.decibelHistory,
                           warningThreshold: audioMonitor.warningThreshold,
                           criticalThreshold: audioMonitor.criticalThreshold)
                .frame(height: 60)
                .padding(.horizontal, 4)
            
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
    }
}

struct SoundLevelBar: View {
    let currentDecibels: Double
    let warningThreshold: Double
    let criticalThreshold: Double
    
    private let maxDecibels: Double = 120.0
    private let barHeight: CGFloat = 6
    
    var body: some View {
        VStack(spacing: 3) {
            // Main bar with indicator
            GeometryReader { geometry in
                let width = geometry.size.width
                let currentProgress = min(max(currentDecibels / maxDecibels, 0), 1.0)
                let warningProgress = warningThreshold / maxDecibels
                let criticalProgress = criticalThreshold / maxDecibels
                
                ZStack(alignment: .leading) {
                    // Background track with color zones
                    HStack(spacing: 0) {
                        // Green zone
                        RoundedRectangle(cornerRadius: barHeight / 2)
                            .fill(Color.green.opacity(0.3))
                            .frame(width: width * CGFloat(warningProgress), height: barHeight)
                        
                        // Yellow zone
                        Rectangle()
                            .fill(Color.yellow.opacity(0.3))
                            .frame(width: width * CGFloat(criticalProgress - warningProgress), height: barHeight)
                        
                        // Red zone
                        RoundedRectangle(cornerRadius: barHeight / 2)
                            .fill(Color.red.opacity(0.3))
                            .frame(width: width * CGFloat(1.0 - criticalProgress), height: barHeight)
                    }
                    .mask(
                        RoundedRectangle(cornerRadius: barHeight / 2)
                            .frame(height: barHeight)
                    )
                    
                    // Filled portion up to current level
                    if currentProgress > 0 {
                        // Determine fill color based on current level
                        let fillColor: Color = {
                            if currentDecibels >= criticalThreshold {
                                return .red
                            } else if currentDecibels >= warningThreshold {
                                return .yellow
                            } else {
                                return .green
                            }
                        }()
                        
                        RoundedRectangle(cornerRadius: barHeight / 2)
                            .fill(fillColor)
                            .frame(width: width * CGFloat(currentProgress), height: barHeight)
                    }
                }
            }
            .frame(height: barHeight)
            
            // Tick marks below the bar (similar to Apple Watch Hearing app)
            GeometryReader { geometry in
                let width = geometry.size.width
                let tickInterval: Double = 20.0 // Major ticks every 20 dB
                let minorTickInterval: Double = 10.0 // Minor ticks every 10 dB
                
                ZStack(alignment: .leading) {
                    // Draw tick marks
                    ForEach(0..<Int(maxDecibels / minorTickInterval + 1), id: \.self) { i in
                        let dbValue = Double(i) * minorTickInterval
                        let progress = dbValue / maxDecibels
                        let isMajorTick = dbValue.truncatingRemainder(dividingBy: tickInterval) == 0
                        
                        VStack(spacing: 2) {
                            // Tick mark
                            Rectangle()
                                .fill(Color.secondary.opacity(isMajorTick ? 0.6 : 0.3))
                                .frame(width: isMajorTick ? 1.5 : 1, height: isMajorTick ? 6 : 3)
                            
                            // Label for major ticks
                            if isMajorTick {
                                Text("\(Int(dbValue))")
                                    .font(.system(size: 7, design: .rounded))
                                    .foregroundColor(.secondary.opacity(0.7))
                            }
                        }
                        .offset(x: width * CGFloat(progress) - (isMajorTick ? 7 : 0.5))
                    }
                }
            }
            .frame(height: 18)
        }
        .padding(.horizontal, 4)
    }
}

struct OscilloscopeView: View {
    let history: [Double]
    let warningThreshold: Double
    let criticalThreshold: Double
    
    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 4) {
                // Y-axis labels
                VStack(alignment: .trailing, spacing: 0) {
                    ForEach([120, 100, 80, 60, 40, 20, 0], id: \.self) { value in
                        Text("\(value)")
                            .font(.system(size: 7, design: .monospaced))
                            .foregroundColor(.green.opacity(0.6))
                            .frame(maxHeight: .infinity)
                    }
                }
                .frame(width: 16)
                
                // Oscilloscope
                ZStack(alignment: .leading) {
                    // Retro CRT-style background
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.black.opacity(0.9))
                
                // Canvas for grid, thresholds, and waveform
                Canvas { context, size in
                    // Vertical tick marks (grid lines)
                    let numberOfVerticalLines = 10
                    for i in 0...numberOfVerticalLines {
                        let x = (size.width / CGFloat(numberOfVerticalLines)) * CGFloat(i)
                        var path = Path()
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: size.height))
                        context.stroke(path, with: .color(Color.green.opacity(0.15)), lineWidth: 0.5)
                    }
                    
                    // Horizontal grid lines (subtle)
                    let numberOfHorizontalLines = 4
                    for i in 0...numberOfHorizontalLines {
                        let y = (size.height / CGFloat(numberOfHorizontalLines)) * CGFloat(i)
                        var path = Path()
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                        context.stroke(path, with: .color(Color.green.opacity(0.1)), lineWidth: 0.5)
                    }
                    
                    // Threshold lines
                    let warningY = size.height * (1 - CGFloat(warningThreshold / 120.0))
                    var warningPath = Path()
                    warningPath.move(to: CGPoint(x: 0, y: warningY))
                    warningPath.addLine(to: CGPoint(x: size.width, y: warningY))
                    context.stroke(warningPath, with: .color(Color.yellow.opacity(0.4)), 
                                 style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    
                    let criticalY = size.height * (1 - CGFloat(criticalThreshold / 120.0))
                    var criticalPath = Path()
                    criticalPath.move(to: CGPoint(x: 0, y: criticalY))
                    criticalPath.addLine(to: CGPoint(x: size.width, y: criticalY))
                    context.stroke(criticalPath, with: .color(Color.red.opacity(0.4)), 
                                 style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    
                    // Waveform with smooth antialiased curves
                    if !history.isEmpty {
                        let stepWidth = size.width / CGFloat(max(history.count - 1, 1))
                        
                        // Create smooth paths for each color zone
                        var greenPath = Path()
                        var yellowPath = Path()
                        var redPath = Path()
                        
                        var lastColor: Color = .clear
                        var lastPoint: CGPoint?
                        
                        // Build continuous paths with smooth curves
                        for index in 0..<history.count {
                            let value = history[index]
                            let x = CGFloat(index) * stepWidth
                            let y = size.height * (1 - CGFloat(min(max(value, 0), 120) / 120.0))
                            let point = CGPoint(x: x, y: y)
                            
                            // Determine color based on current value
                            let color: Color
                            if value >= criticalThreshold {
                                color = .red
                            } else if value >= warningThreshold {
                                color = .yellow
                            } else {
                                color = .green
                            }
                            
                            if let prevPoint = lastPoint {
                                // If color changed, ensure previous path ends at transition point
                                if color != lastColor && lastColor != .clear {
                                    // Complete the previous path to the transition point
                                    if lastColor == .red && !redPath.isEmpty {
                                        redPath.addLine(to: prevPoint)
                                    } else if lastColor == .yellow && !yellowPath.isEmpty {
                                        yellowPath.addLine(to: prevPoint)
                                    } else if lastColor == .green && !greenPath.isEmpty {
                                        greenPath.addLine(to: prevPoint)
                                    }
                                    
                                    // Start new path at transition point
                                    if color == .red {
                                        redPath.move(to: prevPoint)
                                    } else if color == .yellow {
                                        yellowPath.move(to: prevPoint)
                                    } else {
                                        greenPath.move(to: prevPoint)
                                    }
                                }
                                
                                // Add smooth curve to current path
                                let controlPoint = CGPoint(
                                    x: (prevPoint.x + point.x) / 2,
                                    y: (prevPoint.y + point.y) / 2
                                )
                                
                                if color == .red {
                                    if redPath.isEmpty {
                                        redPath.move(to: prevPoint)
                                    }
                                    redPath.addQuadCurve(to: point, control: controlPoint)
                                } else if color == .yellow {
                                    if yellowPath.isEmpty {
                                        yellowPath.move(to: prevPoint)
                                    }
                                    yellowPath.addQuadCurve(to: point, control: controlPoint)
                                } else {
                                    if greenPath.isEmpty {
                                        greenPath.move(to: prevPoint)
                                    }
                                    greenPath.addQuadCurve(to: point, control: controlPoint)
                                }
                            } else {
                                // First point - start appropriate path
                                if color == .red {
                                    redPath.move(to: point)
                                } else if color == .yellow {
                                    yellowPath.move(to: point)
                                } else {
                                    greenPath.move(to: point)
                                }
                            }
                            
                            lastPoint = point
                            lastColor = color
                        }
                        
                        // Smooth stroke style with antialiasing
                        let smoothStyle = StrokeStyle(
                            lineWidth: 0.8,
                            lineCap: .round,
                            lineJoin: .round,
                            miterLimit: 0,
                            dash: [],
                            dashPhase: 0
                        )
                        
                        // Draw glow effects and main lines for each color path
                        func drawPathWithGlow(_ path: Path, color: Color) {
                            if !path.isEmpty {
                                // Multi-layer glow for smooth appearance
                                var glowStyle1 = smoothStyle
                                glowStyle1.lineWidth = 3.5
                                context.stroke(path, with: .color(color.opacity(0.15)), style: glowStyle1)
                                
                                var glowStyle2 = smoothStyle
                                glowStyle2.lineWidth = 2.0
                                context.stroke(path, with: .color(color.opacity(0.25)), style: glowStyle2)
                                
                                var glowStyle3 = smoothStyle
                                glowStyle3.lineWidth = 1.2
                                context.stroke(path, with: .color(color.opacity(0.4)), style: glowStyle3)
                                
                                // Main line with full opacity
                                context.stroke(path, with: .color(color.opacity(0.95)), style: smoothStyle)
                            }
                        }
                        
                        // Draw paths in order (green, yellow, red) so red appears on top
                        drawPathWithGlow(greenPath, color: .green)
                        drawPathWithGlow(yellowPath, color: .yellow)
                        drawPathWithGlow(redPath, color: .red)
                    }
                }
                
                    // CRT-style border
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Color.green.opacity(0.3), lineWidth: 1)
                }
            }
        }
    }
}

struct SettingsView: View {
    @ObservedObject var audioMonitor: AudioMonitor
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("Settings")
                    .font(.headline)
                
                // Warning Threshold
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Circle()
                            .fill(Color.yellow)
                            .frame(width: 8, height: 8)
                        Text("Warning")
                            .font(.caption)
                    }
                    
                    HStack {
                        Text(String(format: "%.0f dB", audioMonitor.warningThreshold))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    
                    Slider(value: $audioMonitor.warningThreshold, in: 60...100, step: 5)
                        .tint(.yellow)
                }
                
                // Critical Threshold
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                        Text("Critical")
                            .font(.caption)
                    }
                    
                    HStack {
                        Text(String(format: "%.0f dB", audioMonitor.criticalThreshold))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    
                    Slider(value: $audioMonitor.criticalThreshold, in: 80...120, step: 5)
                        .tint(.red)
                }
                
                // Info
                VStack(alignment: .leading, spacing: 8) {
                    Text("About Levels")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("85 dB: Prolonged exposure may cause hearing damage")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text("100 dB: Hearing damage can occur quickly")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 8)
        }
        .padding()
        }
    }
}

#Preview {
    ContentView()
}
