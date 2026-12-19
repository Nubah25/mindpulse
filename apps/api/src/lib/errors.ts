import type { NextFunction, Request, Response } from 'express';
import { ZodError } from 'zod';

export class HttpError extends Error {
  constructor(public status: number, message: string, public code = 'error', public details?: Record<string, unknown>) {
    super(message);
  }
}

export const asyncHandler =
  (fn: (req: Request, res: Response, next: NextFunction) => Promise<unknown>) =>
  (req: Request, res: Response, next: NextFunction) =>
    fn(req, res, next).catch(next);

// eslint-disable-next-line @typescript-eslint/no-unused-vars
export function errorHandler(err: unknown, _req: Request, res: Response, _next: NextFunction) {
  if (err instanceof ZodError) {
    return res.status(400).json({ error: { code: 'validation_error', message: 'Invalid input', issues: err.issues } });
  }
  if (err instanceof HttpError) {
    return res.status(err.status).json({ error: { code: err.code, message: err.message, ...err.details } });
  }
  // Request bodies over a route's limit (body-parser): a clear answer, not "something went wrong".
  const type = (err as { type?: unknown } | null)?.type;
  if (type === 'entity.too.large') {
    return res.status(413).json({ error: { code: 'too_large', message: 'This file is too big. Please choose a smaller one.' } });
  }
  if (type === 'entity.parse.failed') {
    return res.status(400).json({ error: { code: 'bad_body', message: 'The request could not be read.' } });
  }
  console.error(err);
  return res.status(500).json({ error: { code: 'internal', message: 'Something went wrong on our side.' } });
}
