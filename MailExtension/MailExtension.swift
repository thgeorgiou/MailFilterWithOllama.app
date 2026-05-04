//
//  MailExtension.swift
//  MailExtension
//
//  Created by Thanasis Georgiou on 2026-04-16.
//

import MailKit

class MailExtension: NSObject, MEExtension {
    func handlerForMessageActions() -> MEMessageActionHandler {
        return MessageActionHandler.shared
    }
}
