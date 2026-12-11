const express = require('express');
const profileController = require('../controllers/profileController');
const pgController = require('../controllers/pgController');
const favouriteController = require('../controllers/favouriteController');
const { requireAuth, requireRole } = require('../middleware/auth');
const { favPgIdParamValidator } = require('../validators/pgValidators');

const router = express.Router();

router.use(requireAuth, requireRole('owner'));

router.get('/profile', profileController.getOwnerProfile);
router.patch('/profile', profileController.updateOwnerProfile);
router.delete('/profile', profileController.deleteAccount);
router.get('/pgs', pgController.getOwnerPgs);
router.get('/pgs/:pgId/favourite-count', favPgIdParamValidator, favouriteController.getOwnerPgFavouriteCount);

module.exports = router;
