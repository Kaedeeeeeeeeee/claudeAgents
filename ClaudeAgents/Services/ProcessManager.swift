import Foundation

actor ProcessManager {
    private var processes: [UUID: ProcessInfo] = [:]

    struct ProcessInfo {
        let id: UUID
        let process: Process
        let startedAt: Date
        var label: String
    }

    func register(id: UUID, process: Process, label: String) {
        processes[id] = ProcessInfo(id: id, process: process, startedAt: Date(), label: label)
    }

    func terminate(id: UUID) {
        guard let info = processes[id], info.process.isRunning else {
            processes.removeValue(forKey: id)
            return
        }
        info.process.terminate()
        processes.removeValue(forKey: id)
    }

    func terminateAll() {
        for (_, info) in processes where info.process.isRunning {
            info.process.terminate()
        }
        processes.removeAll()
    }

    func isRunning(id: UUID) -> Bool {
        processes[id]?.process.isRunning ?? false
    }

    func activeCount() -> Int {
        processes.values.filter { $0.process.isRunning }.count
    }

    func cleanup() {
        processes = processes.filter { $0.value.process.isRunning }
    }
}
