import { Request, Response, NextFunction } from "express";
import { agentService } from "../services/agent.service";

export class AgentController {
  async list(req: Request, res: Response, next: NextFunction) {
    try {
      const q = req.query as Record<string, string>;
      const result = await agentService.getAgents({
        page: q.page ? parseInt(q.page) : 1,
        limit: q.limit ? parseInt(q.limit) : 20,
        search: q.search,
        city: q.city,
        verifiedOnly: q.verifiedOnly === "true",
      });
      res.status(200).json({ success: true, data: result });
    } catch (err) {
      next(err);
    }
  }

  async getById(req: Request, res: Response, next: NextFunction) {
    try {
      const result = await agentService.getAgentById(req.params.id);
      res.status(200).json({ success: true, data: result });
    } catch (err) {
      next(err);
    }
  }
}

export const agentController = new AgentController();
