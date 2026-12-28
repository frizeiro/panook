//
//  main.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit

let application = NSApplication.shared
let appDelegate = AppDelegate()
application.delegate = appDelegate
application.setActivationPolicy(.accessory)
application.run()
