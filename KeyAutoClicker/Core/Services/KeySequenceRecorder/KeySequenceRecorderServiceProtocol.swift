//
//  KeySequenceRecorderServiceProtocol.swift
//  KeyAutoClicker
//

import Combine
import Foundation

enum KeySequenceRecorderMode: Equatable {
    case idle
    case continuous
    case singleCapture
}

protocol KeySequenceRecorderServiceProtocol: AnyObject {
    var mode: KeySequenceRecorderMode { get }
    var modePublisher: AnyPublisher<KeySequenceRecorderMode, Never> { get }
    var capturedStepsPublisher: AnyPublisher<[SequenceStep], Never> { get }

    func startContinuousRecording()
    func startSingleCapture(completion: @escaping (SequenceStep) -> Void)
    func stopRecording() -> [SequenceStep]
    func cancelRecording()
}
