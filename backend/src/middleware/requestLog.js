/** Logs that a request happened. Never its body, headers, query or user. */
export function requestLog(logger) {
  return (req, res, next) => {
    const start = performance.now();
    res.on('finish', () => {
      logger.info({
        method: req.method,
        // The route's own pattern, so that no made-up path ends up in the log.
        route: req.route ? req.baseUrl + req.route.path : '(none)',
        status: res.statusCode,
        ms: Math.round(performance.now() - start),
      }, 'request');
    });
    next();
  };
}
