const express = require('express');
const favouriteController = require('../controllers/favouriteController');
const { requireAuth, requireRole } = require('../middleware/auth');
const { favPgIdParamValidator } = require('../validators/pgValidators');

const router = express.Router();

router.use(requireAuth, requireRole('user'));

router.get('/', favouriteController.getFavourites);
router.post('/:pgId', favPgIdParamValidator, favouriteController.addFavourite);
router.delete('/:pgId', favPgIdParamValidator, favouriteController.removeFavourite);

module.exports = router;
