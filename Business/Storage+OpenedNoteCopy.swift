import Foundation

extension Storage {
    /// Copies a note opened from Finder into a library folder. The original
    /// stays where it is; the folder gets a copy named "Name Copy" (then
    /// "Name Copy 2", …), and the images and files the note links come along
    /// with the copy's links following them. Nil when the file could not be
    /// written, or for a note or folder that is not one of those.
    func copyOpenedNote(_ note: Note, to project: Project) -> Note? {
        guard note.project.isExternal, !project.isTrash, !project.isExternal else { return nil }
        guard note.flushPendingSave(globalStorage: false) else { return nil }
        note.ensureContentLoaded()
        guard !note.loadFailed else { return nil }

        let source = note.url
        let ext = source.pathExtension
        let baseName = source.deletingPathExtension().lastPathComponent
        var destination = project.url.appendingPathComponent(source.lastPathComponent)
        var copyName = baseName + " Copy"
        var copyNumber = 2
        while FileManager.default.fileExists(atPath: destination.path) {
            destination = project.url.appendingPathComponent(copyName).appendingPathExtension(ext)
            copyName = "\(baseName) Copy \(copyNumber)"
            copyNumber += 1
        }

        do {
            try FileManager.default.copyItem(at: source, to: destination)
        } catch {
            AppDelegate.trackError(error, context: "Storage.copyOpenedNote")
            return nil
        }

        let copy = Note(url: destination, with: project)
        copy.load()
        let attachments = note.getAllAttachments()
        if !attachments.isEmpty {
            let before = copy.content.string
            copy.relocateAttachments(attachments, to: project)
            if copy.content.string != before {
                copy.save(globalStorage: false)
            }
        }
        copy.invalidateCache()
        add(copy)
        return copy
    }
}
