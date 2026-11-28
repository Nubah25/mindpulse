import 'express';

declare global {
  namespace Express {
    interface Request {
      user?: { id: string; role: 'patient' | 'admin' | 'pharmacist_reviewer' };
    }
  }
}
export {};
