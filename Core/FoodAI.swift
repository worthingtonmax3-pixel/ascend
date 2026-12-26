import Foundation

struct FoodItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var portion: String
    var kcal: Double
    var protein_g: Double
    var carbs_g: Double
    var fat_g: Double
    enum CodingKeys: String, CodingKey { case name, portion, kcal, protein_g, carbs_g, fat_g }
}

struct FoodGuess: Codable, Equatable {
    var items: [FoodItem]
    var confidence: String
    var note: String
}

enum FoodAIError: LocalizedError, Equatable {
    case noKey, badKey, busy, offline, unreadable, server(Int)
    var errorDescription: String? {
        switch self {
        case .noKey: return "Add your photo key in Settings first. You can still log food by hand."
        case .badKey: return "The key was not accepted. Check it in Settings."
        case .busy: return "The free limit is used up for now. Try again in a minute, or log it by hand."
        case .offline: return "No internet connection. Log it by hand, or try again later."
        case .unreadable: return "No food was recognised. Try a clearer photo, or describe the meal."
        case .server(let code): return "The photo service had a problem (\(code)). Try again."
        }
    }
}

/// Builds the requests and reads the replies. It has no networking, so tests can cover it.
enum FoodAI {
    static let geminiModel = "gemini-helium"
    static let claudeModel = "claude-haiku-5-5"

    static func prompt(_ text: String) -> String {
        let extra = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return """
        Estimate the nutrition of the food \(extra.isEmpty ? "in this photo" : "described here, and in the photo if there is one").
        List each food on its own with a realistic portion in grams or common units. Judge size by the plate, cutlery or packaging. \
        Count cooking oil, sauces and drinks if they are likely. If a nutrition label is readable, use its numbers. \
        If there is no food, return an empty items list. Keep "note" under 15 words and name the largest uncertainty.
        \(extra.isEmpty ? "" : "The person says: \(extra)")
        """
    }

    static func schema(strict: Bool) -> [String: Any] {
        let num = ["type": "number"], str = ["type": "string"]
        var item: [String: Any] = [
            "type": "object",
            "properties": ["name": str, "portion": str, "kcal": num, "protein_g": num, "carbs_g": num, "fat_g": num],
            "required": ["name", "portion", "kcal", "protein_g", "carbs_g", "fat_g"],
        ]
        var root: [String: Any] = [
            "type": "object",
            "properties": [String: Any](),
            "required": ["items", "confidence", "note"],
        ]
        if strict { item["additionalProperties"] = false; root["additionalProperties"] = false }
        root["properties"] = [
            "items": ["type": "array", "items": item] as [String: Any],
            "confidence": ["type": "string", "enum": ["low", "medium", "high"]] as [String: Any],
            "note": str,
        ] as [String: Any]
        return root
    }

    static func request(_ provider: AIProvider, key: String, text: String, jpeg: Data?) throws -> URLRequest {
        var r: URLRequest
        var body: [String: Any]
        switch provider {
        case .gemini:
            r = URLRequest(url: URL(string: "https://generativelanguage.googleapis.com/v1beta/interactions")!)
            r.setValue(key, forHTTPHeaderField: "x-goog-api-key")
            r.setValue("2026-05-20", forHTTPHeaderField: "Api-Revision")
            var input: [[String: Any]] = [["type": "text", "text": prompt(text)]]
            if let jpeg { input.append(["type": "image", "data": jpeg.base64EncodedString(), "mime_type": "image/jpeg"]) }
            body = ["model": geminiModel, "input": input, "store": false,
                    "response_format": ["type": "text", "mime_type": "application/json", "schema": schema(strict: false)] as [String: Any]]
        case .claude:
            r = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
            r.setValue(key, forHTTPHeaderField: "x-api-key")
            r.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
            var content: [[String: Any]] = []
            if let jpeg {
                content.append(["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": jpeg.base64EncodedString()]])
            }
            content.append(["type": "text", "text": prompt(text)])
            body = ["model": claudeModel, "max_tokens": 4000,
                    "messages": [["role": "user", "content": content] as [String: Any]],
                    "output_config": ["format": ["type": "json_schema", "schema": schema(strict: true)] as [String: Any]]]
        }
        r.httpMethod = "POST"
        r.timeoutInterval = 60
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        return r
    }

    static func read(_ provider: AIProvider, status: Int, data: Data) throws -> FoodGuess {
        switch status {
        case 200..<300: break
        case 401, 403: throw FoodAIError.badKey
        case 400:
            // Gemini answers a wrong key with 400.
            let s = String(decoding: data, as: UTF8.self)
            throw s.localizedCaseInsensitiveContains("api key") || s.contains("API_KEY") ? FoodAIError.badKey : FoodAIError.server(400)
        case 429, 529: throw FoodAIError.busy
        default: throw FoodAIError.server(status)
        }
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw FoodAIError.unreadable }
        let blocks: [[String: Any]]
        switch provider {
        case .gemini:
            let steps = root["steps"] as? [[String: Any]] ?? []
            blocks = steps.filter { $0["type"] as? String == "model_output" }.flatMap { $0["content"] as? [[String: Any]] ?? [] }
        case .claude:
            blocks = root["content"] as? [[String: Any]] ?? []
        }
        let text = blocks.filter { $0["type"] as? String == "text" }.compactMap { $0["text"] as? String }.joined()
        guard let from = text.firstIndex(of: "{"), let to = text.lastIndex(of: "}"), from < to,
              var guess = try? JSONDecoder().decode(FoodGuess.self, from: Data(text[from...to].utf8)) else { throw FoodAIError.unreadable }
        // A wild value is not saved as it stands.
        guess.items = guess.items.map {
            var i = $0
            i.kcal = min(max(i.kcal, 0), 5000); i.protein_g = min(max(i.protein_g, 0), 500)
            i.carbs_g = min(max(i.carbs_g, 0), 900); i.fat_g = min(max(i.fat_g, 0), 500)
            return i
        }
        guard !guess.items.isEmpty else { throw FoodAIError.unreadable }
        return guess
    }
}
