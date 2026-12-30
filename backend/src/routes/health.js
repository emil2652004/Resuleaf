import { Router } from 'express';

export const healthRoutes = () => Router().get('/health', (req, res) => res.json({ status: 'ok' }));
