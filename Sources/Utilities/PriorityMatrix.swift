import Foundation

// MARK: - Priority Matrix Calculator
// Based on the Reddit productivity system

struct PriorityMatrix {
    
    /// Evaluates an email and suggests priority based on urgency and importance
    /// Reference: https://www.reddit.com/r/productivity/comments/3pscyq/how_i_figure_out_what_to_work_on_using_a/
    static func suggestPriority(
        for email: EmailMessage,
        urgencyIndicators: [String] = [],
        importanceIndicators: [String] = []
    ) -> EmailPriority {
        let urgencyScore = calculateUrgency(email: email, indicators: urgencyIndicators)
        let importanceScore = calculateImportance(email: email, indicators: importanceIndicators)
        
        // Matrix mapping:
        // High Urgency + High Importance = AZONNALI (Do now)
        // High Urgency + Medium Importance = SÜRGŐS (Do soon)
        // Medium Urgency + High Importance = FONTOS (Schedule)
        // Low Urgency + Medium Importance = TODO (Plan)
        // Low Urgency + Low Importance = INFO (Eliminate/Archive)
        
        if urgencyScore >= 7 && importanceScore >= 7 {
            return .azonnali
        } else if urgencyScore >= 7 && importanceScore >= 4 {
            return .surgos
        } else if urgencyScore >= 4 && importanceScore >= 7 {
            return .fontos
        } else if urgencyScore >= 3 && importanceScore >= 4 {
            return .todo
        } else {
            return .info
        }
    }
    
    private static func calculateUrgency(email: EmailMessage, indicators: [String]) -> Int {
        var score = 0
        
        // Check subject and body for urgency keywords
        let content = (email.subject + " " + email.body).lowercased()
        
        let urgentKeywords = [
            "azonnal", "sürgős", "urgent", "asap", "deadline", "határidő",
            "ma", "today", "holnap", "tomorrow", "kritikus", "critical"
        ] + indicators
        
        for keyword in urgentKeywords {
            if content.contains(keyword.lowercased()) {
                score += 2
            }
        }
        
        // Check email age (older = less urgent)
        let hoursSinceReceived = Date().timeIntervalSince(email.date) / 3600
        if hoursSinceReceived < 2 {
            score += 3
        } else if hoursSinceReceived < 24 {
            score += 1
        }
        
        // Check if flagged
        if email.isFlagged {
            score += 2
        }
        
        return min(score, 10)
    }
    
    private static func calculateImportance(email: EmailMessage, indicators: [String]) -> Int {
        var score = 0
        
        // Check subject and body for importance keywords
        let content = (email.subject + " " + email.body).lowercased()
        
        let importantKeywords = [
            "fontos", "important", "projekt", "project", "döntés", "decision",
            "megbeszélés", "meeting", "szerződés", "contract", "jóváhagyás", "approval"
        ] + indicators
        
        for keyword in importantKeywords {
            if content.contains(keyword.lowercased()) {
                score += 2
            }
        }
        
        // Check sender importance (could be based on VIP list)
        // For now, just a placeholder
        let vipDomains = ["ceo", "director", "manager", "vezérigazgató"]
        if vipDomains.contains(where: { email.sender.address.lowercased().contains($0) }) {
            score += 3
        }
        
        // Check if it's a direct email (not CC)
        if email.recipients.count == 1 {
            score += 2
        }
        
        return min(score, 10)
    }
    
    /// Returns a description of what action should be taken based on priority
    static func actionDescription(for priority: EmailPriority) -> String {
        switch priority {
        case .azonnali:
            return "Azonnal cselekedj! Ez sürgős ÉS fontos."
        case .surgos:
            return "Hamarosan cselekedj! Ez sürgős, de lehet delegálni."
        case .fontos:
            return "Ütemezd be! Ez fontos, de nem sürgős."
        case .todo:
            return "Tervezd meg vagy delegáld! Alacsony prioritás."
        case .info:
            return "Archivált vagy töröld! Nem sürgős, nem fontos."
        case .none:
            return "Nincs prioritás beállítva."
        }
    }
    
    /// Returns the quadrant number (1-4) based on the Reddit system
    static func quadrant(for priority: EmailPriority) -> Int {
        let score = priority.urgencyImportanceScore
        
        if score.urgent >= 2 && score.important >= 2 {
            return 1 // Do it now
        } else if score.urgent >= 2 && score.important < 2 {
            return 2 // Schedule it
        } else if score.urgent < 2 && score.important >= 2 {
            return 3 // Delegate it
        } else {
            return 4 // Eliminate it
        }
    }
}
