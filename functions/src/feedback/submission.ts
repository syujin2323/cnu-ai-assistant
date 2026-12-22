import { Ajv } from "ajv";

import feedbackRequestSchema from "./feedback_request.schema.json" with { type: "json" };

const validateRequest = new Ajv({ strict: true, allErrors: false }).compile(
  feedbackRequestSchema,
);

export type FeedbackCategory = "bug" | "idea" | "other";
export type FeedbackPlatform = "android" | "ios";

export interface FeedbackRequestBody {
  id: string;
  category: FeedbackCategory | null;
  text: string;
  appVersion: string;
  platform: FeedbackPlatform;
}

declare const normalized: unique symbol;

export type FeedbackSubmission = Readonly<FeedbackRequestBody> & {
  readonly [normalized]: true;
};

export const FEEDBACK_TEXT_LENGTH = { low: 5, high: 1000 } as const;

export function isFeedbackRequest(body: unknown): body is FeedbackRequestBody {
  return validateRequest(body);
}

export function normalizeSubmission(
  body: FeedbackRequestBody,
): FeedbackSubmission | null {
  const text = body.text.trim();
  const length = [...text].length;
  if (length < FEEDBACK_TEXT_LENGTH.low || length > FEEDBACK_TEXT_LENGTH.high) {
    return null;
  }
  return {
    id: body.id,
    category: body.category,
    text,
    appVersion: body.appVersion,
    platform: body.platform,
  } as FeedbackSubmission;
}
