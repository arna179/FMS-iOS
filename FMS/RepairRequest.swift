import Foundation
import SwiftData

enum RequestStatus: String {
    case accepted = "Принята"
    case assigned = "Назначена"
    case awaitingReview = "Ждёт проверки жителем"
    case closed = "Закрыта"
}

struct RepairRequest: Identifiable {
    let id: Int
    let title: String
    let location: String
    let description: String
    let status: RequestStatus
    let receivedAt: String

    var nextStep: String {
        switch status {
        case .accepted: return "Диспетчер назначит мастера."
        case .assigned: return "Мастер свяжется с вами, чтобы согласовать визит."
        case .awaitingReview: return "Житель проверяет результат ремонта."
        case .closed: return "Ремонт проверен. Обращение завершено."
        }
    }

    static let samples: [RepairRequest] = [
        .init(id: 125, title: "Протечка трубы", location: "ЖК «Арман» · кв. 42",
              description: "Под раковиной течёт труба. Вода скапливается на дне шкафа.",
              status: .accepted, receivedAt: "11 ноября, 15:00"),
        .init(id: 126, title: "Не горит свет на лестничной площадке",
              location: "ЖК «Арман» · подъезд 2, этаж 3",
              description: "Лампа рядом с лестницей не включается.",
              status: .assigned, receivedAt: "11 ноября, 13:20"),
        .init(id: 127, title: "Дверь в подъезд", location: "ЖК «Арман» · подъезд 1",
              description: "Доводчик заменили. Нужно проверить, закрывается ли дверь.",
              status: .awaitingReview, receivedAt: "10 ноября, 10:05"),
        .init(id: 128, title: "Шум вентиляции", location: "ЖК «Арман» · кв. 51",
              description: "Мастер закрепил решётку. Шум больше не слышен.",
              status: .closed, receivedAt: "9 ноября, 19:10")
    ]
}

enum RequestCategory: String, CaseIterable, Identifiable {
    case plumbing = "Сантехника"
    case electricity = "Электрика"
    case commonArea = "Территория и общее имущество"
    case other = "Другое"

    var id: Self { self }
}

enum RequestPlace: String, CaseIterable, Identifiable {
    case apartment = "Квартира"
    case entrance = "Подъезд"
    case courtyard = "Двор"

    var id: Self { self }
}

@Model
final class SavedRepairRequest {
    var number: Int
    var category: String
    var details: String
    var createdAt: Date
    var place: String?

    init(number: Int, category: RequestCategory, details: String, place: RequestPlace? = nil) {
        self.number = number
        self.category = category.rawValue
        self.details = details
        self.createdAt = .now
        self.place = place?.rawValue
    }

    var displayRequest: RepairRequest {
        RepairRequest(
            id: number,
            title: String(details.split(separator: "\n").first ?? Substring(category)),
            location: place.map { "ЖК «Арман» · \($0)" } ?? "ЖК «Арман» · кв. 42",
            description: details,
            status: .accepted,
            receivedAt: createdAt.formatted(
                .dateTime.day().month(.wide).hour().minute()
                    .locale(Locale(identifier: "ru_KZ"))
            )
        )
    }
}
