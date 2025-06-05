//
//  ViewController.swift
//  AutoClicker
//
//  Created by Henry Abrahamsen on 3/29/23.
//

import Quartz
import Cocoa

class ViewController: NSViewController {

    let macroID:NSUserInterfaceItemIdentifier = NSUserInterfaceItemIdentifier(rawValue: "MacroItem")
    let newMacroID:NSUserInterfaceItemIdentifier = NSUserInterfaceItemIdentifier(rawValue: "NewMacroItem")
    
    @IBOutlet weak var MainCollectionView: NSCollectionView!
    
    
    var macros:[Macro] = [.init(type: CGMouseButton.left, key: .init(key: "A", mods: .command), globalIndex: 0)]
    
    override func viewDidLoad() {
        super.viewDidLoad()

        MainCollectionView.register(MacroItem.self, forItemWithIdentifier: macroID)
        MainCollectionView.register(NewMacroItem.self, forItemWithIdentifier: newMacroID)

        configureLayout()
        
        load()
    }
    
    func configureLayout() {
        let gridLayout = NSCollectionViewGridLayout()
        gridLayout.minimumInteritemSpacing = 30.0
        gridLayout.minimumLineSpacing = 10.0
        gridLayout.maximumNumberOfColumns = 1
        gridLayout.minimumItemSize = NSSize(width: self.view.frame.width, height: 120)
        gridLayout.maximumItemSize = NSSize(width: 999999, height: 120)
        MainCollectionView.collectionViewLayout = gridLayout
    }

    override var representedObject: Any? {
        didSet {
        // Update the view, if already loaded.
        }
    }
    
    @IBAction func AddKeybind(_ sender: Any) {
        macros.append(.init(type: .left, delay: 1000.0, globalIndex: macros.count))
        MainCollectionView.reloadData()
    }
    
    @IBAction func QuitApp(_ sender: Any) {
        
    }
}

extension ViewController: NSCollectionViewDelegate, NSCollectionViewDataSource{
    
    func collectionView(_ collectionView: NSCollectionView, numberOfItemsInSection section: Int) -> Int {
        return macros.count + 1
    }
    
    func collectionView(_ collectionView: NSCollectionView, itemForRepresentedObjectAt indexPath: IndexPath) -> NSCollectionViewItem {
        if indexPath.item < macros.count {
            let macro = macros[indexPath.item]
            guard let item = collectionView.makeItem(withIdentifier: macroID, for: indexPath) as? MacroItem else {
                return NSCollectionViewItem()
            }
            
            item.delegate = self
            item.shortcutKeyView.changedCombo = item.save
            item.index = indexPath.item
            item.shortcutKeyView.setKey(newKey: macro.key)
            
            item.shortcutKeyView.isCalled = item.toggleClicking

            item.macro = macro
            item.updateMacro(macro)
            
            //        item.shortcutKeyView.associatedUserDefaultsKey = "Key \(index)"
            
            
            return item
        }else{
            guard let item = collectionView.makeItem(withIdentifier: newMacroID, for: indexPath) as? NewMacroItem else {
                return NSCollectionViewItem()
            }
            item.delegate = self
            
            return item
        }
    }
}

extension ViewController: MacroDelegate {
    func save(macro:Macro, at: Int) {
        macros[at] = macro
        // Get the URL for the file to save
        guard let fileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent("macros.json") else {
            fatalError("Failed to create file URL.")
        }

        // Encode the array to JSON and save to file
        let encoder = JSONEncoder()
        do {
            let data = try encoder.encode(macros)
            try data.write(to: fileURL)
        } catch {
            fatalError("Failed to encode and save data: \(error)")
        }
    }
    
    // Not From Delegate
    func load(){
        // Get the URL for the file to load
        guard let fileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent("macros.json") else {
            fatalError("Failed to create file URL.")
        }
        
        if FileManager.default.fileExists(atPath: fileURL.path) {
            
            // Decode the data from the file to an array of persons
            let decoder = JSONDecoder()
            do {
                let data = try Data(contentsOf: fileURL)
                macros = try decoder.decode([Macro].self, from: data)
            } catch {
                fatalError("Failed to decode and load data: \(error)")
            }
        }
    }
    
    func delete(_ at: Int) {
        macros.remove(at: at)
        
        MainCollectionView.reloadData()
    }
    
//    func duplicate(_ at: Int) {
//        macros.append(macros[at])
//
//        MainCollectionView.reloadData()
//    }
    
    func add(macro: Macro) {
        macros.append(macro)
        
        MainCollectionView.reloadData()
    }
}

class NewMacroItem: NSCollectionViewItem {
    var delegate: MacroDelegate?
    @IBAction func CreateNewMacro(_ sender: Any) {
        delegate?.add(macro: .init())
    }
}

class MacroItem: NSCollectionViewItem {
    @IBOutlet weak var shortcutKeyView: KeyShortcutView!
    @IBOutlet weak var ToggleClickButton: NSButton!
    
    @IBOutlet weak var SoundSelector: NSPopUpButton!
    
    @IBOutlet weak var DelayTextFieldCell: NSTextFieldCell!
    @IBOutlet weak var CPSTextFieldCell: NSTextFieldCell!
    @IBOutlet weak var ClickTypeButton: NSButton!
    
    var autoClickerTimer: Timer?
    var delegate: MacroDelegate?
    
    var macro = Macro(type: .right)
    var index = -1
    
    override func viewDidLoad() {
        ToggleClickButton.bezelColor = .darkGray
    }
    
    func updateMacro(_ macro: Macro){
        let CPSString = String(format: "%.2f", 1000.0 / macro.delay)
        CPSTextFieldCell.title = CPSString
        
        let delayString = String(format: "%.0f", macro.delay)
        DelayTextFieldCell.title = delayString
        
        if macro.type == .left {
            ClickTypeButton.title = "Left Click"
        } else if macro.type == .right {
            ClickTypeButton.title = "Right Click"
        } else if macro.type == .center {
            ClickTypeButton.title = "Middle Click"
        }
        
        
        SoundSelector.removeAllItems()
        SoundSelector.addItems(withTitles: sounds)
        SoundSelector.selectItem(withTitle: macro.sound)
    }
    
    override func viewDidAppear() {
        AppDelegate.showWarning(window: self.view.window!)
    }
    
    @IBAction func DelayChanged(_ sender: Any) {
        macro.delay = Double(DelayTextFieldCell.title) ?? 1000.0
        
        if macro.delay < 20 {
            macro.delay = 20
            DelayTextFieldCell.title = "20"
        }
        
        let CPSString = String(format: "%.2f", 1000.0 / macro.delay)
        CPSTextFieldCell.title = CPSString
        
        save()
    }
    
    @IBAction func CPSChanged(_ sender: Any) {
        let enteredCPS = (Double(CPSTextFieldCell.title) ?? 1000.0) > 0 ?
        Double(CPSTextFieldCell.title) ?? 1000.0 : Double(0.001)
        
        
        macro.delay = 1000.0 / (enteredCPS)
        
        if macro.delay < 20 {
            macro.delay = 20
            CPSTextFieldCell.title = "50.00"
        }
        
        let delayString = String(format: "%.0f", macro.delay)
        DelayTextFieldCell.title = delayString
//        CPSTextFieldCell.title = enteredCPS
        
        save()
    }
    
    @IBAction func ChangeClickType(_ sender: Any) {
        if macro.type == .left {
            macro.type = CGMouseButton.right
            (sender as! NSButton).title = "Right Click"
        } else if macro.type == .right {
            //            macro.type = CGMouseButton.center
            //            (sender as! NSButton).title = "Middle Click"
            //        } else if macro.type == .center {
            macro.type = CGMouseButton.left
            (sender as! NSButton).title = "Left Click"
        }else {
            macro.type = CGMouseButton.right
            (sender as! NSButton).title = "Right Click"
        }
        
        save()
    }
    
    @IBAction func ToggleRandomDelay(_ sender: Any) {
        if let button = sender as? NSButton {
            macro.addRandomDelay = (button.state == NSControl.StateValue.on)
            save()
        }
    }
    
    @IBAction func ToggleFlipY(_ sender: Any) {
        if let button = sender as? NSButton {
            macro.flipYOnClick = (button.state == NSControl.StateValue.on)
            save()
        }
    }
    
    @IBAction func ToggleWiggle(_ sender: Any) {
        if let button = sender as? NSButton {
            macro.addRandomMouse = (button.state == NSControl.StateValue.on)
            save()
        }
    }
    
    @IBAction func ToggleClick(_ sender: Any) {
        toggleClicking()
    }
    
    func toggleClicking(){
        if autoClickerTimer != nil {
            stopClicking()
            ToggleClickButton.bezelColor = .darkGray
            ToggleClickButton.title = "Start"
        }else{
            startClicking()
            ToggleClickButton.bezelColor = .green
            ToggleClickButton.title = "Stop"
        }
    }
    
    var sound: NSSound?
    
    func startClicking() {
        autoClickerTimer?.invalidate()
        if macro.addRandomDelay {
            startScatteredClicking()
        }else{
            startContinuousClicking()
        }
    }
    
    private func startContinuousClicking(){
        let interval = macro.delay
        
        autoClickerTimer = Timer.scheduledTimer(withTimeInterval: interval / 1000.0, repeats: true) { [weak self] _ in
            self?.performClick()
        }
    }
    
    private func startScatteredClicking() {
        let baseInterval = macro.delay
        autoClickerTimer = Timer.scheduledTimer(withTimeInterval: baseInterval / 1000.0, repeats: true) { [weak self] _ in

            // wait random amount of time between 0 and 5% seconds
            let randomPercentage = Double.random(in: 0.02...0.10)
            let interval = baseInterval * randomPercentage
            _ = Timer.scheduledTimer(withTimeInterval: interval / 1000.0, repeats: false) { [weak self] _ in
                self?.performClick()
            }
        }
    }
//    private func scheduleNextClick() {
//        let baseInterval = macro.delay
//        let randomPercentage = Double.random(in: -0.1...0.1) // Random percentage between -5% to +5%
//        let interval = baseInterval + baseInterval * randomPercentage
//        
//        autoClickerTimer = Timer.scheduledTimer(withTimeInterval: interval / 1000.0, repeats: false) { [weak self] _ in
//            self?.performClick()
//            self?.scheduleNextClick()
//        }
//    }
    
    private func performClick() {
        var mousePosition = NSEvent.mouseLocation
        
        print(mousePosition)
        
        let xMod = !macro.addRandomMouse ? 0 : Double.random(in: -2...2)
        let yMod = !macro.addRandomMouse ? 0 : Double.random(in: -2...2)
        var randomPosition = NSPoint(x: mousePosition.x + xMod, y: mousePosition.y + yMod)
        
        if !macro.flipYOnClick {
            let screen = screenContainingPoint(mousePosition)
            let screenHeight = screen?.frame.size.height ?? 0
            print(screenHeight)
            randomPosition.y = screenHeight - randomPosition.y
        }
        
//        randomPosition = NSPoint(x: 100, y: 100)
        
        var mouseDownType = CGEventType.leftMouseDown
        var mouseUpType = CGEventType.leftMouseUp
        
        if macro.type == .right {
            mouseDownType = CGEventType.rightMouseDown
            mouseUpType = CGEventType.rightMouseUp
        }
        
        let mouseDown = CGEvent(mouseEventSource: nil, mouseType: mouseDownType, mouseCursorPosition: randomPosition, mouseButton: macro.type)
        let mouseUp = CGEvent(mouseEventSource: nil, mouseType: mouseUpType, mouseCursorPosition: randomPosition, mouseButton: macro.type)
        
        
        mouseDown?.post(tap: .cghidEventTap)
        mouseUp?.post(tap: .cghidEventTap)
        
        if macro.sound != "No Sound" {
            sound?.stop()
            sound = NSSound(named: macro.sound)
            sound?.play()
        }
    }
    
    func stopClicking(){
        autoClickerTimer?.invalidate()
        autoClickerTimer = nil
    }
    
    func screenContainingPoint(_ point: NSPoint) -> NSScreen? {
        for screen in NSScreen.screens {
            if NSMouseInRect(point, screen.frame, false) {
                return screen
            }
        }
        return nil
    }
    
    @IBAction func Delete(_ sender: Any) {
        self.delegate?.delete(index)
    }
    
    @IBAction func Duplicate(_ sender: Any) {
        self.delegate?.add(macro: macro)    }
    
    func save(){
        delegate?.save(macro:macro, at: index)
    }
    
    
    @IBAction func SoundSelected(_ sender: Any) {
        macro.sound = SoundSelector.titleOfSelectedItem ?? "No Sound"
        if macro.sound != "No Sound" {
            NSSound(named: macro.sound)?.play()
        }
        save()
    }
}

struct Macro: Codable {
    var type: CGMouseButton = .left
    var delay: Double = 1000.0
    var key = KeyShortcut()
    var globalIndex: Int = 0
    var sound: String = "No Sound"
    var addRandomMouse: Bool = false
    var addRandomDelay: Bool = false
    var flipYOnClick: Bool = false
    
    internal init(type: CGMouseButton = .left, delay: Double = 1000.0, key: KeyShortcut = KeyShortcut(), globalIndex: Int = 0, sound: String = "Purr") {
        self.type = type
        self.delay = delay
        self.key = key
        self.globalIndex = globalIndex
        self.sound = sound
    }
    
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type.rawValue, forKey: .type)
        try container.encode(delay, forKey: .delay)
        try container.encode(key.keyStringValue(), forKey: .key)
        try container.encode(key.modsStringValue(), forKey: .mods)
        try container.encode(sound, forKey: .sound)
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = CGMouseButton(rawValue: try container.decode(UInt32.self, forKey: .type))!
        delay = try container.decode(Double.self, forKey: .delay)
        
        let keyCode = try container.decode(String.self, forKey: .key)
        let modCode = try container.decode(String.self, forKey: .mods)
        key = KeyShortcut.loadFrom(keyData: keyCode, modsData: modCode)
    }
    
    enum CodingKeys: String, CodingKey {
        case type
        case delay
        case key
        case mods
        case sound
    }
}

protocol MacroDelegate {
    func save(macro:Macro, at: Int)
    func delete(_ at: Int)
    func add(macro: Macro)
}

class DelayTextField: NSTextField {

    private var digit: Int = 1000
    
    override func textDidChange(_ notification: Notification) {
        if let newDigit = Int(stringValue) {
            digit = newDigit
        }
        stringValue = String(digit)
    }
}

class CPSTextField: NSTextField {

    private var digit: Float = 1
    
    override func textDidChange(_ notification: Notification) {
        if let newDigit = Float(stringValue) {
            digit = newDigit
        }
        stringValue = String(digit)
    }
//
//    override func textDidChange(_ notification: Notification) {
//
//    }
}


var sounds = [
    "No Sound",
    "Basso",
    "Blow",
    "Bottle",
    "Frog",
    "Funk",
    "Glass",
    "Hero",
    "Morse",
    "Ping",
    "Pop",
    "Purr",
    "Sosumi",
    "Submarine",
    "Tink"
]
