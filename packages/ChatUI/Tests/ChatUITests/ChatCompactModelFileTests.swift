import AppKit
import ChatHistoryModel
import ChatModeTypes
import Postbox
import TelegramCore
import TelegramTheme
import TGUIKit
import XCTest
@testable import ChatUI

private final class StubModelPreviewView: NSView, ChatModelPreviewView {
    var openHandler: (() -> Void)?
    var fetchHandler: (() -> Void)?
    var fallbackHandler: (() -> Void)?
    func update(path: String?, fileName: String?, mimeType: String?, backgroundColor: NSColor, foregroundColor: NSColor, isDark: Bool) {}
}

extension ChatHistoryMediaModeTests {
    func testPreviewableModelFileKeepsItsFileRowInsteadOfASummaryBubble() throws {
        ChatModelPreviewHooks.install(ChatModelPreviewHooks(canPreview: { fileName, _, _ in fileName == "ring.stl" },
                                                            makeView: { StubModelPreviewView() }, open: { _ in }))
        let context = try sharedCardAccount()
        let peer = user(PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(2)), name: "Sender")
        let model = TelegramMediaFile(fileId: MediaId(namespace: Namespaces.Media.LocalFile, id: 21), partialReference: nil, resource: LocalFileMediaResource(fileId: 21),
                                      previewRepresentations: [], videoThumbnails: [], immediateThumbnailData: nil, mimeType: "model/stl", size: 4096,
                                      attributes: [.FileName(fileName: "ring.stl")], alternativeRepresentations: [])
        XCTAssertTrue(ChatModelPreviewHooks.canPreview(model))
        let message = bubbleMessage(flags: [.Incoming], peer: peer, author: peer, media: [model])
        let entry: ChatHistoryEntry = .MessageEntry(message, message.index, true, .bubble, .Full(rank: nil, rankType: .none, header: .normal), nil, .init())
        let interaction = ChatInteraction(chatLocation: .peer(peer.id), context: context, mode: .history)
        XCTAssertNotNil(ChatCompactAttachmentItem.make(CGSize(width: 460, height: 0), entry: entry, interaction: interaction, presentation: theme))
    }

    func testPreviewableModelFileReservesItsPreviewAboveTheFileRow() throws {
        ChatModelPreviewHooks.install(ChatModelPreviewHooks(canPreview: { fileName, _, _ in fileName == "ring.stl" },
                                                            makeView: { StubModelPreviewView() }, open: { _ in }))
        let context = try sharedCardAccount()
        let peer = user(PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(2)), name: "Sender")
        let interaction = ChatInteraction(chatLocation: .peer(peer.id), context: context, mode: .history)
        func document(_ id: Int64, name: String, mime: String) -> Message {
            let file = TelegramMediaFile(fileId: MediaId(namespace: Namespaces.Media.LocalFile, id: id), partialReference: nil, resource: LocalFileMediaResource(fileId: id),
                                         previewRepresentations: [], videoThumbnails: [], immediateThumbnailData: nil, mimeType: mime, size: 4096,
                                         attributes: [.FileName(fileName: name)], alternativeRepresentations: [])
            return bubbleMessage(id: Int32(id), flags: [.Incoming], peer: peer, author: peer, media: [file])
        }
        let model = document(22, name: "ring.stl", mime: "model/stl")
        let plain = document(23, name: "ring.bin", mime: "application/octet-stream")
        for renderType in [ChatItemRenderType.bubble, .list] {
            let width: CGFloat = 460
            let modelEntry = ChatHistoryEntry.MessageEntry(model, model.index, false, renderType, .Full(rank: nil, rankType: .none, header: .normal), nil, .init())
            let plainEntry = ChatHistoryEntry.MessageEntry(plain, plain.index, false, renderType, .Full(rank: nil, rankType: .none, header: .normal), nil, .init())
            let modelItem = try XCTUnwrap(prepareRows([modelEntry], interaction: interaction, width: width).first as? ChatCompactAttachmentItem, "\(renderType)")
            let plainItem = try XCTUnwrap(prepareRows([plainEntry], interaction: interaction, width: width).first as? ChatCompactAttachmentItem, "\(renderType)")
            XCTAssertGreaterThan(modelItem.height - plainItem.height, 100, "\(renderType)")
            let modelDrawn = try XCTUnwrap(modelItem.audioRow(width: width, live: nil), "\(renderType)")
            let plainDrawn = try XCTUnwrap(plainItem.audioRow(width: width, live: nil), "\(renderType)")
            XCTAssertNotNil(modelDrawn.body["model"], "\(renderType)")
            XCTAssertNil(plainDrawn.body["model"], "\(renderType)")
        }
    }
}
