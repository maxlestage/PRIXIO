import Foundation

/// A table of 16-bit weights trained by Training/train.py: one row per feature bucket,
/// one column per class. Features are hashed into the buckets, so the model carries no
/// dictionary.
public struct HashedModel: Sendable {
    public let buckets: Int
    public let classes: Int
    /// Turns the integer scores back into logits.
    public let scale: Float
    let bias: [Int16]
    let weights: [Int16]

    public enum LoadError: Error {
        case missing(String)
        case damaged(String)
    }

    /// Reads `<name>.bin`: "PXM1", the number of buckets and classes, the scale, the
    /// bias of each class, then the weights, row by row. Little endian.
    public init(named name: String, in bundle: Bundle) throws {
        guard let url = bundle.url(forResource: name, withExtension: "bin") else {
            throw LoadError.missing(name)
        }
        try self.init(data: Data(contentsOf: url), name: name)
    }

    init(data: Data, name: String) throws {
        guard data.count >= 16, data.prefix(4) == Data("PXM1".utf8) else {
            throw LoadError.damaged(name)
        }
        func word(_ offset: Int) -> UInt32 {
            data.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self)) }
        }
        let buckets = Int(word(4))
        let classes = Int(word(8))
        guard buckets > 0, buckets & (buckets - 1) == 0, classes > 0,
              data.count == 16 + 2 * classes * (buckets + 1)
        else { throw LoadError.damaged(name) }
        let values: [Int16] = data.withUnsafeBytes { raw in
            (0..<(classes * (buckets + 1))).map {
                Int16(littleEndian: raw.loadUnaligned(fromByteOffset: 16 + 2 * $0, as: Int16.self))
            }
        }
        self.buckets = buckets
        self.classes = classes
        self.scale = Float(bitPattern: word(12))
        self.bias = Array(values[..<classes])
        self.weights = Array(values[classes...])
    }

    @inline(__always)
    func bucket(_ feature: String) -> Int {
        Int(Words.hash(feature)) & (buckets - 1)
    }

    /// The score of each class: its bias plus the weights of every feature, as often as
    /// the feature appears.
    public func scores(_ features: [String]) -> [Int] {
        var scores = bias.map(Int.init)
        for feature in features {
            let row = bucket(feature) * classes
            for column in 0..<classes {
                scores[column] += Int(weights[row + column])
            }
        }
        return scores
    }

    public var byteCount: Int { 16 + 2 * classes * (buckets + 1) }
}

/// A model that sorts a request into one of its classes.
public struct Classifier: Sendable {
    public let model: HashedModel
    public let classes: [String]

    /// Words, pairs of words and pieces of words (3 to 5 letters).
    static func features(_ tokens: [String]) -> [String] {
        var features: [String] = []
        for (index, token) in tokens.enumerated() {
            features.append("w|" + token)
            if index + 1 < tokens.count {
                features.append("b|" + token + "|" + tokens[index + 1])
            }
            let padded = Array("^" + token + "$")
            for length in 3...5 where padded.count >= length {
                for start in 0...(padded.count - length) {
                    features.append("c|" + String(padded[start..<(start + length)]))
                }
            }
        }
        return features
    }

    public func scores(_ tokens: [String]) -> [Int] {
        model.scores(Self.features(tokens))
    }

    /// The most likely class and how sure the model is (0 to 1).
    public func predict(_ tokens: [String]) -> (label: String, confidence: Double) {
        let scores = scores(tokens)
        let logits = scores.map { Double($0) / Double(model.scale) }
        let top = logits.max() ?? 0
        let weights = logits.map { exp($0 - top) }
        let total = weights.reduce(0, +)
        let best = scores.indices.max { scores[$0] < scores[$1] } ?? 0
        return (classes[best], weights[best] / total)
    }
}

/// What a word of a request is.
public enum Tag: String, Sendable, CaseIterable {
    case other = "O"
    case type = "TYPE"
    case brand = "BRAND"
    case model = "MODEL"
    case storage = "STORAGE"
    case size = "SIZE"
    case colour = "COLOR"
    case condition = "COND"
    case price = "PRICE"
}

/// A model that reads a request from left to right and says what each word is.
public struct Tagger: Sendable {
    public let model: HashedModel
    public let tags: [Tag]

    private static func shape(_ token: String) -> String {
        if token.allSatisfy(\.isNumber) { return "d\(min(token.count, 5))" }
        if token.allSatisfy(\.isLetter) { return "a" }
        return "x"
    }

    public func tag(_ tokens: [String]) -> [Tag] {
        var result: [Tag] = []
        var previous = "^"
        var previous2 = "^"
        for (index, token) in tokens.enumerated() {
            let before = index > 0 ? tokens[index - 1] : "^"
            let after = index + 1 < tokens.count ? tokens[index + 1] : "$"
            let before2 = index > 1 ? tokens[index - 2] : "^"
            let after2 = index + 2 < tokens.count ? tokens[index + 2] : "$"
            let features = [
                "B",
                "w|" + token,
                "s|" + Self.shape(token),
                "p|" + String(token.prefix(3)),
                "x|" + String(token.suffix(3)),
                "w-1|" + before,
                "w+1|" + after,
                "w-2|" + before2,
                "w+2|" + after2,
                "s-1|" + (index > 0 ? Self.shape(before) : "^"),
                "s+1|" + (index + 1 < tokens.count ? Self.shape(after) : "$"),
                "u|" + (Words.units.contains(token) ? "1" : "0"),
                "u+1|" + (Words.units.contains(after) ? "1" : "0"),
                "i|\(min(index, 3))",
                "w-1w|" + before + "|" + token,
                "t-1|" + previous,
                "t-2t-1|" + previous2 + "|" + previous,
                "t-1w|" + previous + "|" + token,
            ]
            let scores = model.scores(features)
            // The first of the best, as numpy's argmax.
            var best = 0
            for candidate in scores.indices where scores[candidate] > scores[best] {
                best = candidate
            }
            result.append(tags[best])
            previous2 = previous
            previous = tags[best].rawValue
        }
        return result
    }
}
