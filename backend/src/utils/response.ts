import { Response } from 'express';
import { ApiResponse } from '../types/index';

export const sendResponse = <T>(
  res: Response,
  statusCode: number,
  success: boolean,
  message: string,
  data?: T
): Response => {
  const body: ApiResponse<T> = { success, message, data };
  return res.status(statusCode).json(body);
};
