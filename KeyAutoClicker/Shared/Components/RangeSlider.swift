//
//  RangeSlider.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

struct RangeSlider: View {
    @Binding var range: ClosedRange<Double>
    let bounds: ClosedRange<Double>
    
    private let thumbSize: CGFloat = 16
    private let trackHeight: CGFloat = 4
    
    var body: some View {
        GeometryReader { geometry in
            let totalWidth = geometry.size.width
            let usableWidth = max(1, totalWidth - thumbSize)
            let startX = thumbSize / 2
            let centerY = geometry.size.height / 2
            
            let lowerFraction = (range.lowerBound - bounds.lowerBound) / (bounds.upperBound - bounds.lowerBound)
            let upperFraction = (range.upperBound - bounds.lowerBound) / (bounds.upperBound - bounds.lowerBound)
            
            let lowerX = startX + CGFloat(lowerFraction) * usableWidth
            let upperX = startX + CGFloat(upperFraction) * usableWidth
            
            ZStack {
                // Full track
                RoundedRectangle(cornerRadius: trackHeight / 2)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: usableWidth, height: trackHeight)
                    .position(x: startX + usableWidth / 2,
                              y: centerY)
                
                // Active range – extends to knob edges
                RoundedRectangle(cornerRadius: trackHeight / 2)
                    .fill(Color.accentColor)
                    .frame(
                        width: max(thumbSize,
                                   (upperX - lowerX) + thumbSize),
                        height: trackHeight
                    )
                    .position(x: (lowerX + upperX) / 2,
                              y: centerY)
                
                // Lower thumb
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: thumbSize, height: thumbSize)
                    .position(x: lowerX, y: centerY)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let clampedX = min(max(value.location.x,
                                                       startX),
                                                   startX + usableWidth)
                                
                                let fraction = (clampedX - startX) / usableWidth
                                let newValue = bounds.lowerBound
                                    + Double(fraction) * (bounds.upperBound - bounds.lowerBound)
                                
                                let minGap = 0.05 * (bounds.upperBound - bounds.lowerBound)
                                let capped = min(newValue, range.upperBound - minGap)
                                
                                range = max(bounds.lowerBound, capped)...range.upperBound
                            }
                    )
                
                // Upper thumb
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: thumbSize, height: thumbSize)
                    .position(x: upperX, y: centerY)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let clampedX = min(max(value.location.x,
                                                       startX),
                                                   startX + usableWidth)
                                
                                let fraction = (clampedX - startX) / usableWidth
                                let newValue = bounds.lowerBound
                                    + Double(fraction) * (bounds.upperBound - bounds.lowerBound)
                                
                                let minGap = 0.05 * (bounds.upperBound - bounds.lowerBound)
                                let capped = max(newValue, range.lowerBound + minGap)
                                
                                range = range.lowerBound...min(bounds.upperBound, capped)
                            }
                    )
            }
        }
    }
}

