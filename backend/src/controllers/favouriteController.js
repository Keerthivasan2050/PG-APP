const Favourite = require('../models/Favourite');
const PgListing = require('../models/PgListing');
const { AppError } = require('../utils/errors');

async function getFavourites(req, res, next) {
  try {
    const favs = await Favourite.find({ userId: req.user._id })
      .sort({ createdAt: -1 })
      .populate('pgId');

    const pgs = favs
      .filter((f) => f.pgId && f.pgId.status === 'published')
      .map((f) => ({
        ...f.pgId.toJSON(),
        isFavourited: true,
        favouritedAt: f.createdAt,
      }));

    return res.status(200).json({
      success: true,
      count: pgs.length,
      favourites: pgs,
    });
  } catch (err) {
    return next(err);
  }
}

async function addFavourite(req, res, next) {
  try {
    const { pgId } = req.params;
    const pg = await PgListing.findById(pgId);
    if (!pg || pg.status !== 'published') {
      return next(new AppError('PG listing not found', 404));
    }

    const result = await Favourite.updateOne(
      { userId: req.user._id, pgId: pg._id },
      { $setOnInsert: { userId: req.user._id, pgId: pg._id } },
      { upsert: true }
    );

    const newlyCreated = Boolean(result.upsertedCount && result.upsertedCount > 0);
    let updatedPg = pg;

    if (newlyCreated) {
      updatedPg = await PgListing.findByIdAndUpdate(
        pg._id,
        { $inc: { favouriteCount: 1 } },
        { returnDocument: 'after' }
      );
    }

    return res.status(newlyCreated ? 201 : 200).json({
      success: true,
      alreadyFavourited: !newlyCreated,
      message: newlyCreated
        ? 'PG added to favourites'
        : 'PG is already in your favourites',
      pgId: pg._id.toString(),
      favouriteCount: updatedPg.favouriteCount,
    });
  } catch (err) {
    return next(err);
  }
}

async function removeFavourite(req, res, next) {
  try {
    const { pgId } = req.params;
    const deleted = await Favourite.findOneAndDelete({
      userId: req.user._id,
      pgId,
    });

    if (!deleted) {
      return res.status(200).json({
        success: true,
        removed: false,
        message: 'PG was not in your favourites',
      });
    }

    const updatedPg = await PgListing.findOneAndUpdate(
      { _id: pgId, favouriteCount: { $gt: 0 } },
      { $inc: { favouriteCount: -1 } },
      { returnDocument: 'after' }
    );

    return res.status(200).json({
      success: true,
      removed: true,
      message: 'PG removed from favourites',
      pgId,
      favouriteCount: updatedPg ? updatedPg.favouriteCount : 0,
    });
  } catch (err) {
    return next(err);
  }
}

async function getOwnerPgFavouriteCount(req, res, next) {
  try {
    const { pgId } = req.params;
    const pg = await PgListing.findById(pgId);
    if (!pg) {
      return next(new AppError('PG listing not found', 404));
    }

    if (pg.ownerId.toString() !== req.user._id.toString()) {
      return next(
        new AppError('Forbidden: you can only view favourite counts for your own PG', 403)
      );
    }

    const exactCount = await Favourite.countDocuments({ pgId: pg._id });
    if (pg.favouriteCount !== exactCount) {
      await PgListing.updateOne({ _id: pg._id }, { $set: { favouriteCount: exactCount } });
    }

    // Strict privacy rule: return ONLY aggregate count, never user PII or identities
    return res.status(200).json({
      success: true,
      pgId: pg._id.toString(),
      pgName: pg.pgName,
      favouriteCount: exactCount,
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  getFavourites,
  addFavourite,
  removeFavourite,
  getOwnerPgFavouriteCount,
};
