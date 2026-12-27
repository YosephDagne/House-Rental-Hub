import { Response, NextFunction } from "express";
import { AuthenticatedRequest } from "../middleware/auth.middleware";
import { rentalRequestService } from "../services/rental-request.service";

export class RentalRequestController {
  async create(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const request = await rentalRequestService.createRequest(
        req.user!.id,
        req.body,
      );
      res.status(201).json({
        success: true,
        message: "Rental request posted successfully.",
        data: { request },
      });
    } catch (err) {
      next(err);
    }
  }

  async list(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const q = req.query as Record<string, string>;
      const result = await rentalRequestService.getRequests({
        page: q.page ? parseInt(q.page) : 1,
        limit: q.limit ? parseInt(q.limit) : 20,
        city: q.city,
        propertyType: q.propertyType,
        maxBudget: q.maxBudget ? parseFloat(q.maxBudget) : undefined,
        status: q.status,
        search: q.search,
        mine: q.mine === "true",
        userId: req.user?.id,
      });
      res.status(200).json({ success: true, data: result });
    } catch (err) {
      next(err);
    }
  }

  async updateStatus(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ) {
    try {
      const request = await rentalRequestService.updateStatus(
        req.params.id,
        req.user!.id,
        req.user!.role,
        req.body?.status,
      );
      res.status(200).json({
        success: true,
        message: "Rental request updated.",
        data: { request },
      });
    } catch (err) {
      next(err);
    }
  }

  async remove(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      await rentalRequestService.deleteRequest(
        req.params.id,
        req.user!.id,
        req.user!.role,
      );
      res.status(200).json({
        success: true,
        message: "Rental request deleted.",
      });
    } catch (err) {
      next(err);
    }
  }
}

export const rentalRequestController = new RentalRequestController();
