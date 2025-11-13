//
//  AudioMonitor.swift
//  NoiseAlert Watch App
//
//  Created by Andrei Balasanov on 10/11/2025.
//

import AVFoundation
import SwiftUI
import WatchKit

class AudioMonitor: NSObject, ObservableObject {
    @Published var currentDecibels: Double = 0.0
    @Published var isMonitoring: Bool = false
    @Published var decibelHistory: [Double] = []
    @Published var warningThreshold: Double = 85.0
    @Published var criticalThreshold: Double = 100.0
    
    private var audioRecorder: AVAudioRecorder?
    private var timer: Timer?
    private let maxHistoryCount = 50
    private var recentReadings: [Double] = []
    private let smoothingWindowSize = 5
    private var lastAlertTime: Date?
    private let alertCooldownSeconds: TimeInterval = 10.0
    private var currentAlertLevel: AlertLevel = .none
    
    // Simulator test data
    private var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
    private var testDataIndex: Int = 0
    private var testData: [Double] = []
    
    enum AlertLevel {
        case none
        case warning
        case critical
    }
    
    override init() {
        super.init()
        if isSimulator {
            generateTestData()
        } else {
            setupAudioSession()
            setupRecorder()
        }
    }
    
    private func generateTestData() {
        // Generate 5 minutes of test data (300 seconds * 10 samples per second = 3000 data points)
        let totalDataPoints = 3000
        testData.removeAll()
        
        // Create realistic patterns over 5 minutes
        for i in 0..<totalDataPoints {
            let timeInSeconds = Double(i) / 10.0 // 10 samples per second
            
            // Base level with slow variation
            let baseLevel = 70.0 + sin(timeInSeconds / 30.0) * 10.0
            
            // Add periodic louder sections (practice intensity)
            let intensityWave = sin(timeInSeconds / 45.0) * 15.0
            
            // Add some shorter bursts
            let burstWave = sin(timeInSeconds / 8.0) * 8.0
            
            // Combine waves
            var level = baseLevel + intensityWave + burstWave
            
            // Add some critical peaks every minute or so
            if Int(timeInSeconds) % 60 < 5 {
                level += 20.0 + sin(timeInSeconds * 2.0) * 10.0
            }
            
            // Add random variation to make it look natural
            let randomVariation = Double.random(in: -3.0...3.0)
            level += randomVariation
            
            // Clamp to realistic range
            level = max(60, min(110, level))
            
            testData.append(level)
        }
    }
    
    private func setupAudioSession() {
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: [])
            try audioSession.setActive(true)
        } catch {
            print("Failed to set up audio session: \(error.localizedDescription)")
        }
    }
    
    private func setupRecorder() {
        let documentPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioURL = documentPath.appendingPathComponent("temp.m4a")
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        do {
            audioRecorder = try AVAudioRecorder(url: audioURL, settings: settings)
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.prepareToRecord()
        } catch {
            print("Failed to set up audio recorder: \(error.localizedDescription)")
        }
    }
    
    func startMonitoring() {
        isMonitoring = true
        testDataIndex = 0 // Reset test data to beginning
        recentReadings.removeAll()
        
        if isSimulator {
            timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
                self?.updateTestDecibels()
            }
        } else {
            audioRecorder?.record()
            timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
                self?.updateDecibels()
            }
        }
    }
    
    func stopMonitoring() {
        if !isSimulator {
            audioRecorder?.stop()
        }
        timer?.invalidate()
        timer = nil
        isMonitoring = false
        currentAlertLevel = .none
        recentReadings.removeAll()
    }
    
    private func updateTestDecibels() {
        guard !testData.isEmpty else { return }
        
        // Get current test data point
        let rawDecibels = testData[testDataIndex]
        testDataIndex = (testDataIndex + 1) % testData.count // Loop back to start
        
        // Apply smoothing for more precise, stable readings
        let smoothedDecibels = applySmoothng(to: rawDecibels)
        
        DispatchQueue.main.async {
            self.currentDecibels = smoothedDecibels
            self.decibelHistory.append(smoothedDecibels)
            
            if self.decibelHistory.count > self.maxHistoryCount {
                self.decibelHistory.removeFirst()
            }
            
            self.checkThresholds()
        }
    }
    
    private func updateDecibels() {
        guard let recorder = audioRecorder, recorder.isRecording else { return }
        
        recorder.updateMeters()
        let averagePower = recorder.averagePower(forChannel: 0)
        
        // Convert power to decibels (approximate dB SPL)
        // The formula converts the recorder's dB value (which is relative to full scale)
        // to an approximate dB SPL value
        let rawDecibels = Double(averagePower) + 120.0
        
        // Clamp the values to a reasonable range
        let clampedDecibels = max(0, min(120, rawDecibels))
        
        // Apply smoothing for more precise, stable readings
        let smoothedDecibels = applySmoothng(to: clampedDecibels)
        
        DispatchQueue.main.async {
            self.currentDecibels = smoothedDecibels
            self.decibelHistory.append(smoothedDecibels)
            
            if self.decibelHistory.count > self.maxHistoryCount {
                self.decibelHistory.removeFirst()
            }
            
            self.checkThresholds()
        }
    }
    
    private func checkThresholds() {
        let newAlertLevel: AlertLevel
        
        if currentDecibels >= criticalThreshold {
            newAlertLevel = .critical
        } else if currentDecibels >= warningThreshold {
            newAlertLevel = .warning
        } else {
            newAlertLevel = .none
            currentAlertLevel = .none
            return
        }
        
        // Only trigger alert if we've exceeded cooldown period or alert level increased
        let shouldAlert: Bool
        if let lastAlert = lastAlertTime {
            let timeSinceLastAlert = Date().timeIntervalSince(lastAlert)
            shouldAlert = timeSinceLastAlert >= alertCooldownSeconds || 
                         (newAlertLevel == .critical && currentAlertLevel == .warning)
        } else {
            shouldAlert = true
        }
        
        if shouldAlert && newAlertLevel != .none {
            triggerAlert(level: newAlertLevel)
            lastAlertTime = Date()
            currentAlertLevel = newAlertLevel
        }
    }
    
    private func triggerAlert(level: AlertLevel) {
        switch level {
        case .warning:
            // Warning: Gentle double-tap pattern (tap-tap)
            // First tap
            WKInterfaceDevice.current().play(.notification)
            // Second tap after short delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                WKInterfaceDevice.current().play(.notification)
            }
            
        case .critical:
            // Critical: Urgent multi-pulse pattern (strong-tap-tap-tap)
            // Strong initial pulse
            WKInterfaceDevice.current().play(.directionUp)
            // Rapid sequence of pulses
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                WKInterfaceDevice.current().play(.directionUp)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                WKInterfaceDevice.current().play(.directionUp)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                WKInterfaceDevice.current().play(.directionUp)
            }
            
        case .none:
            break
        }
    }
    
    private func applySmoothng(to newValue: Double) -> Double {
        // Add new reading to the window
        recentReadings.append(newValue)
        
        // Keep only the most recent readings
        if recentReadings.count > smoothingWindowSize {
            recentReadings.removeFirst()
        }
        
        // Calculate weighted moving average (more weight on recent values)
        if recentReadings.isEmpty {
            return newValue
        }
        
        var weightedSum: Double = 0.0
        var totalWeight: Double = 0.0
        
        for (index, value) in recentReadings.enumerated() {
            let weight = Double(index + 1) // Linear weighting: older values have less weight
            weightedSum += value * weight
            totalWeight += weight
        }
        
        return weightedSum / totalWeight
    }
    
    func resetHistory() {
        decibelHistory.removeAll()
        recentReadings.removeAll()
    }
}

