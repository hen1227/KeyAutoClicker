//
//  FormatCPS.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

func formatCPS(delayMS value: Double) -> String {
    let cps = 1000.0 / value
    let formatted = String(format: "%.2f", cps)
    
    return formatted.hasSuffix("00") ? String(Int(cps)) :
           formatted.hasSuffix("0") ? String(format: "%.1f", cps) :
           formatted
}
