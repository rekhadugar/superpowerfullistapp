import { GoogleGenAI } from '@google/genai';

import { canonicalAisles } from './aisles';
import { LlmClient, LlmSuggestion } from './categorize';

export const geminiModel = 'gemini-3.5-flash-lite';

const responseSchema = {
  type: 'object',
  properties: {
    category: { type: 'string', enum: [...canonicalAisles] },
    cleanTitle: { type: 'string' },
    extractedTags: { type: 'array', items: { type: 'string' } },
    confidence: { type: 'number' },
  },
  required: ['category', 'cleanTitle', 'extractedTags', 'confidence'],
};

export function parseModelJson(text: string): LlmSuggestion {
  const parsed = JSON.parse(text) as Partial<LlmSuggestion>;
  return {
    category: typeof parsed.category === 'string' ? parsed.category : '',
    cleanTitle: typeof parsed.cleanTitle === 'string' ? parsed.cleanTitle : '',
    extractedTags: Array.isArray(parsed.extractedTags)
      ? parsed.extractedTags.filter((tag): tag is string => typeof tag === 'string')
      : [],
    confidence: typeof parsed.confidence === 'number' ? parsed.confidence : 0,
  };
}

export function createGeminiClient(apiKey: string): LlmClient {
  const ai = new GoogleGenAI({ apiKey });
  return {
    async categorize(title: string): Promise<LlmSuggestion> {
      const response = await ai.models.generateContent({
        model: geminiModel,
        contents: `Shopping item:\n${title}`,
        // No temperature, topP, topK, or penalties: gemini-3.5-flash-lite rejects them.
        // thinkingLevel stays unset so the model keeps its MINIMAL default.
        config: {
          systemInstruction:
            'Assign one aisle from the allowed category names. cleanTitle is the product name without quantity, store, or notes. extractedTags are the leftover notes. confidence is from 0 to 1.',
          responseMimeType: 'application/json',
          responseJsonSchema: responseSchema,
        },
      });
      const text = response.text;
      if (!text) throw new Error('Empty model response');
      return parseModelJson(text);
    },
  };
}
