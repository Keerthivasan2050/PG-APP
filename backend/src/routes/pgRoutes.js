const express = require('express');
const pgController = require('../controllers/pgController');
const { requireAuth, optionalAuth, requireRole } = require('../middleware/auth');
const {
  createOrUpdatePgValidator,
  nearbyQueryValidator,
  pgIdParamValidator,
  compareValidator,
} = require('../validators/pgValidators');

const router = express.Router();

router.get('/', optionalAuth, pgController.listPgs);
router.get('/nearby', optionalAuth, nearbyQueryValidator, pgController.getNearbyPgs);
router.post('/compare', optionalAuth, compareValidator, pgController.comparePgs);
router.get('/:id', optionalAuth, pgIdParamValidator, pgController.getPgById);
router.post('/', requireAuth, requireRole('owner'), createOrUpdatePgValidator, pgController.createPg);
router.patch('/:id', requireAuth, requireRole('owner'), pgIdParamValidator, createOrUpdatePgValidator, pgController.updatePg);
router.delete('/:id', requireAuth, requireRole('owner'), pgIdParamValidator, pgController.deletePg);
router.post('/:id/report', requireAuth, pgIdParamValidator, pgController.reportPg);

module.exports = router;
