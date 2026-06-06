import Foundation

/// Adapter for the Sam reply pipeline.
///
/// Sunflower already runs on Anthropic Claude. The production wiring should call
/// the existing Sam endpoint (same prompt, same eval suite reviewed by your
/// physicians/psychiatrists). The local mock below is so this repo runs offline
/// for reviewers — drop it and inject a real `RemoteSamResponder` against your
/// API and the rest of the engine works unchanged.
protocol SamResponder {
    func reply(toUserText: String, turnIndex: Int) async -> String
}

/// Offline mock so a reviewer can demo the voice loop without an API key.
/// Returns short, CBT-flavored deflections — NOT a clinical replacement for Sam.
struct LocalSamResponder: SamResponder {
    func reply(toUserText: String, turnIndex: Int) async -> String {
        let text = toUserText.lowercased()
        if text.contains("want") || text.contains("crav") || text.contains("urge") {
            return "Cravings peak fast and pass fast — usually under fifteen minutes. " +
                   "What's around you right now? Let's name three things you can see."
        }
        if text.contains("alone") || text.contains("nobody") || text.contains("can't sleep") {
            return "You're not alone right now. I'm here, and so is your streak — " +
                   "you've put real work into this. Talk to me. What's running through your head?"
        }
        if text.contains("relapse") || text.contains("drank") || text.contains("used") {
            return "One slip doesn't erase your progress. We can talk about it without judgment. " +
                   "What happened just before it?"
        }
        if turnIndex == 1 {
            return "Hey. I'm listening. Take a breath, and tell me what's going on right now."
        }
        return "Okay. Stay with me. What's the next thing on your mind?"
    }
}

/// Production responder. Hook this up to Sunflower's existing Sam endpoint.
/// Kept here as a single edit-point so the engine code never has to change.
struct RemoteSamResponder: SamResponder {
    let endpoint: URL
    let bearerToken: String
    let urlSession: URLSession

    func reply(toUserText: String, turnIndex: Int) async -> String {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try? JSONSerialization.data(withJSONObject: [
            "user_text": toUserText,
            "turn_index": turnIndex,
            "surface": "voice"
        ])

        do {
            let (data, _) = try await urlSession.data(for: request)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let reply = json["reply"] as? String {
                return reply
            }
        } catch {
            // Fail closed to a safe, non-clinical line. The transport-level error
            // is intentionally not surfaced to the user mid-craving.
        }
        return "I'm having trouble connecting. Take a slow breath — I'll be right back."
    }
}
