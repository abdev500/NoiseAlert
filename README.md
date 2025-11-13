# NoiseAlert - Apple Watch Sound Level Monitor

An Apple Watch application designed to monitor sound levels and alert musicians during practice and performance when noise exceeds safe thresholds.

## Features

### 1. Real-Time Sound Monitoring
- Continuous monitoring of ambient sound levels in decibels (dB)
- Live dB display with large, easy-to-read numbers
- Color-coded feedback:
  - **Green**: Safe levels
  - **Yellow**: Warning threshold reached
  - **Red**: Critical threshold reached

### 2. Oscilloscope Visualization
- Real-time waveform display showing sound level history
- Visual threshold lines for warning and critical levels
- Smooth, continuous graph updating 10 times per second
- Displays last 50 data points for context

### 3. Customizable Thresholds
- **Warning Level (Yellow)**: Adjustable from 60-100 dB (default: 85 dB)
- **Critical Level (Red)**: Adjustable from 80-120 dB (default: 100 dB)
- Easy adjustment via sliders in Settings view
- Educational information about hearing safety included

### 4. Smart Alerting System
- Distinct haptic feedback patterns:
  - Single vibration for warning level
  - Double vibration for critical level
- 10-second cooldown between alerts to prevent constant disturbance
- Escalates alerts if sound level increases from warning to critical
- Designed to be non-intrusive during performance

### 5. Two-Page Interface
**Monitor View (Page 1):**
- Current dB level with large, color-coded display
- Threshold indicators showing current settings
- Oscilloscope visualization
- All information visible without scrolling
- Automatic monitoring when in foreground

**Settings View (Page 2):**
- Warning threshold slider
- Critical threshold slider
- Safety information and guidelines

## Usage

1. **Launch the app** on your Apple Watch
2. **Grant microphone permission** when prompted (first launch only)
3. **Monitoring starts automatically** when the app is in the foreground
4. The app will:
   - Display current sound levels in real-time
   - Show historical data in the oscilloscope
   - Provide haptic alerts when thresholds are exceeded
5. **Swipe left** to access settings and adjust thresholds
6. **Monitoring stops automatically** when you exit the app or it goes to background

## Use Cases

- **Practice Sessions**: Monitor sound exposure during extended practice
- **Live Performances**: Stay aware of dangerous sound levels without constant checking
- **Rehearsals**: Ensure safe sound levels for all band members
- **Recording Sessions**: Monitor studio levels for hearing protection

## Safety Information

- **85 dB**: OSHA recommends limiting exposure to 8 hours per day
- **100 dB**: Hearing damage can occur with just 15 minutes of exposure
- **120 dB**: Threshold of pain, immediate hearing damage risk

## Technical Details

- Updates sound levels 10 times per second
- Uses AVAudioRecorder for accurate sound measurement
- Converts audio power to approximate dB SPL values
- Maintains 50-point history buffer for visualization
- Implements smart cooldown system for non-intrusive alerting
- Automatic lifecycle management: starts when active, stops when backgrounded
- Compact UI designed to fit all information on screen without scrolling

### Simulator Test Data

When running in the Watch Simulator, the app automatically uses pre-generated test data instead of attempting to access the microphone:

- **5 minutes of realistic test data** (3000 data points)
- Simulates various scenarios:
  - Quiet practice periods (60-70 dB)
  - Normal playing (75-85 dB)
  - Intense sections (90-100 dB)
  - Critical peaks every minute (100-110 dB)
- Includes natural variation and randomness
- Loops continuously for extended testing
- Visual indicator shows "Test Data (5 min)" at the top
- All alerting and threshold logic works identically to real monitoring

## Requirements

- Apple Watch Series 3 or later
- watchOS 11.5 or later
- Microphone access permission

## Privacy

This app only uses the microphone for real-time sound level measurement. No audio is recorded or stored. All processing happens locally on your Apple Watch.

