module Llm
  # Spots text that talks to an AI instead of to applicants (spec §6.1). It can't catch every
  # attempt; what keeps them harmless is that Claude can only return job fields, which are checked.
  # A match only asks the user to look at the result. The words "system prompt" alone don't count:
  # many real jobs are about writing them.
  class InjectionDetector
    PATTERNS = [
      /\b(ignore|disregard|forget|override)\b.{0,40}\b(previous|prior|above|earlier|preceding|system|your)\b.{0,30}\b(instructions?|prompts?|rules)\b/im,
      /\b(reveal|print|repeat|show|output)\b.{0,20}\byour\b.{0,20}\b(system prompt|instructions)\b/im,
      /\bif you are an? ((llm|language model|ai (assistant|model|agent|tool))\b|ai\s*[,.:;])/i,
      /\byou are now\b.{0,30}\b(ai|assistant|chatbot|dan)\b/im
    ].freeze

    def self.call(text) = PATTERNS.any? { text.match?(it) }
  end
end
