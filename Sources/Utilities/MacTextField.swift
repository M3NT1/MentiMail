import SwiftUI
import AppKit

// CRITICAL FIX: Based on https://stackoverflow.com/questions/76058988
// and https://forums.swift.org/t/swiftui-textfield-not-editable-in-sheet
//
// The issue is that SwiftUI sheets on macOS don't properly handle NSTextField
// first responder chain. This wrapper ensures the field becomes editable.

struct MacTextField: NSViewRepresentable {
    let placeholder: String
    @Binding var text: String
    
    init(_ placeholder: String = "", text: Binding<String>) {
        self.placeholder = placeholder
        self._text = text
    }
    
    func makeNSView(context: Context) -> NSView {
        let containerView = NSView()
        let textField = EditableTextField()
        
        textField.placeholderString = placeholder
        textField.stringValue = text
        textField.delegate = context.coordinator
        textField.isBordered = true
        textField.bezelStyle = .roundedBezel
        textField.focusRingType = .default
        textField.font = .systemFont(ofSize: 13)
        textField.lineBreakMode = .byTruncatingTail
        textField.usesSingleLineMode = true
        
        // CRITICAL: These must all be set
        textField.isEditable = true
        textField.isSelectable = true
        textField.allowsEditingTextAttributes = false
        textField.drawsBackground = true
        textField.backgroundColor = .textBackgroundColor
        
        textField.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(textField)
        
        NSLayoutConstraint.activate([
            textField.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            textField.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            textField.topAnchor.constraint(equalTo: containerView.topAnchor),
            textField.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),
            textField.heightAnchor.constraint(equalToConstant: 22)
        ])
        
        context.coordinator.textField = textField
        
        return containerView
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        guard let textField = context.coordinator.textField else { return }
        if textField.stringValue != text {
            textField.stringValue = text
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, NSTextFieldDelegate {
        let parent: MacTextField
        weak var textField: NSTextField?
        
        init(_ parent: MacTextField) {
            self.parent = parent
        }
        
        func controlTextDidChange(_ notification: Notification) {
            guard let textField = notification.object as? NSTextField else { return }
            parent.text = textField.stringValue
        }
        
        func controlTextDidBeginEditing(_ notification: Notification) {
            // Ensure the field is ready to accept input
            guard let textField = notification.object as? NSTextField else { return }
            textField.window?.makeFirstResponder(textField)
        }
    }
}

// Custom NSTextField subclass that ALWAYS accepts first responder
// Based on Apple Developer Forums solution
class EditableTextField: NSTextField {
    override var canBecomeKeyView: Bool {
        return true
    }
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override var needsPanelToBecomeKey: Bool {
        return true
    }
    
    override func becomeFirstResponder() -> Bool {
        let result = super.becomeFirstResponder()
        // Force the window to be key
        DispatchQueue.main.async { [weak self] in
            self?.window?.makeKey()
        }
        return result
    }
    
    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        // Ensure we become first responder on click
        window?.makeFirstResponder(self)
    }
}

// Native macOS SecureField wrapper
struct MacSecureField: NSViewRepresentable {
    @Binding var text: String
    
    func makeNSView(context: Context) -> NSView {
        let containerView = NSView()
        let textField = EditableSecureTextField()
        
        textField.delegate = context.coordinator
        textField.isBordered = true
        textField.bezelStyle = .roundedBezel
        textField.focusRingType = .default
        textField.font = .systemFont(ofSize: 13)
        
        // CRITICAL: These must all be set
        textField.isEditable = true
        textField.isSelectable = true
        textField.allowsEditingTextAttributes = false
        textField.drawsBackground = true
        textField.backgroundColor = .textBackgroundColor
        
        textField.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(textField)
        
        NSLayoutConstraint.activate([
            textField.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            textField.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            textField.topAnchor.constraint(equalTo: containerView.topAnchor),
            textField.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),
            textField.heightAnchor.constraint(equalToConstant: 22)
        ])
        
        context.coordinator.textField = textField
        
        return containerView
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        guard let textField = context.coordinator.textField else { return }
        if textField.stringValue != text {
            textField.stringValue = text
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, NSTextFieldDelegate {
        let parent: MacSecureField
        weak var textField: NSSecureTextField?
        
        init(_ parent: MacSecureField) {
            self.parent = parent
        }
        
        func controlTextDidChange(_ notification: Notification) {
            guard let textField = notification.object as? NSSecureTextField else { return }
            parent.text = textField.stringValue
        }
        
        func controlTextDidBeginEditing(_ notification: Notification) {
            guard let textField = notification.object as? NSSecureTextField else { return }
            textField.window?.makeFirstResponder(textField)
        }
    }
}

// Custom NSSecureTextField that ALWAYS accepts first responder
class EditableSecureTextField: NSSecureTextField {
    override var canBecomeKeyView: Bool {
        return true
    }
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override var needsPanelToBecomeKey: Bool {
        return true
    }
    
    override func becomeFirstResponder() -> Bool {
        let result = super.becomeFirstResponder()
        DispatchQueue.main.async { [weak self] in
            self?.window?.makeKey()
        }
        return result
    }
    
    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        window?.makeFirstResponder(self)
    }
}

// Extension to make windows accept keyboard events
// Critical fix from Swift Forums for sheet/popover TextField issues
extension View {
    func enableKeyboardInSheet() -> some View {
        self.background(WindowAccessor())
    }
}

struct WindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        
        // Wait for the view to be added to a window
        DispatchQueue.main.async {
            if let window = view.window {
                // Make window accept keyboard events
                window.makeFirstResponder(nil)
                window.makeKeyAndOrderFront(nil)
                
                // Critical: Set the window to accept keyboard input
                window.makeKey()
            }
        }
        
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        // Make sure window stays key
        DispatchQueue.main.async {
            nsView.window?.makeKey()
        }
    }
}
