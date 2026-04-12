/**
 * Builds a Mongoose query with filtering, sorting, field selection, and pagination.
 *
 * Usage in a controller:
 *   const features = new QueryFeatures(Resource.find(), req.query)
 *     .filter()
 *     .sort()
 *     .selectFields()
 *     .paginate();
 *
 *   const data = await features.query.populate('resourceType');
 *   const pagination = await features.getPaginationInfo(Resource);
 *
 * Supported query params:
 *   ?search=B2                            → name search (case-insensitive regex)
 *   ?status=available&capacity[gte]=20   → filtering
 *   ?sort=-createdAt,name                → sorting (- prefix = descending)
 *   ?fields=name,status,location         → field selection
 *   ?page=2&limit=10                     → pagination
 */
class QueryFeatures {
  constructor(query, queryString) {
    this.query = query;
    this.queryString = queryString;
    this.filterObj = {};
  }

  /**
   * Filtering: converts query params into Mongoose filter operators.
   * Supports: gte, gt, lte, lt, ne
   *
   * Example: ?status=available&capacity[gte]=20
   * Becomes: { status: 'available', capacity: { $gte: 20 } }
   */
  filter() {
    const queryObj = { ...this.queryString };

    // Remove non-filter params
    const excludedFields = ['page', 'limit', 'sort', 'fields', 'search'];
    excludedFields.forEach((field) => delete queryObj[field]);

    // Add $ prefix to comparison operators (gte → $gte, etc.)
    let queryStr = JSON.stringify(queryObj);
    queryStr = queryStr.replace(
      /\b(gte|gt|lte|lt|ne)\b/g,
      (match) => `$${match}`
    );

    this.filterObj = JSON.parse(queryStr);
    this.query = this.query.find(this.filterObj);
    return this;
  }

  /**
   * Search: case-insensitive regex match on the 'name' field.
   *
   * Example: ?search=B2
   * Becomes: { name: { $regex: 'B2', $options: 'i' } }
   */
  search() {
    if (this.queryString.search) {
      const searchRegex = { name: { $regex: this.queryString.search, $options: 'i' } };
      this.query = this.query.find(searchRegex);
      this.filterObj = { ...this.filterObj, ...searchRegex };
    }
    return this;
  }

  /**
   * Sorting: comma-separated fields, prefix with - for descending.
   * Default: -createdAt (newest first)
   *
   * Example: ?sort=-createdAt,name
   */
  sort() {
    if (this.queryString.sort) {
      const sortBy = this.queryString.sort.split(',').join(' ');
      this.query = this.query.sort(sortBy);
    } else {
      this.query = this.query.sort('-createdAt');
    }
    return this;
  }

  /**
   * Field selection: only return specified fields.
   * Always excludes __v.
   *
   * Example: ?fields=name,status,location
   */
  selectFields() {
    if (this.queryString.fields) {
      const fields = this.queryString.fields.split(',').join(' ');
      this.query = this.query.select(fields);
    } else {
      this.query = this.query.select('-__v');
    }
    return this;
  }

  /**
   * Pagination: page and limit.
   * Defaults: page 1, limit 10
   *
   * Example: ?page=2&limit=10 → skip 10, return 10
   */
  paginate() {
    const page = parseInt(this.queryString.page, 10) || 1;
    const limit = parseInt(this.queryString.limit, 10) || 10;
    const skip = (page - 1) * limit;

    this.page = page;
    this.limit = limit;
    this.query = this.query.skip(skip).limit(limit);
    return this;
  }

  /**
   * Returns pagination metadata for the response.
   *
   * @param {Model} Model - The Mongoose model to count documents
   * @returns {{ page, limit, totalDocs, totalPages }}
   */
  async getPaginationInfo(Model, baseFilter = {}) {
    const totalDocs = await Model.countDocuments({ ...baseFilter, ...this.filterObj });
    const totalPages = Math.ceil(totalDocs / this.limit);

    return {
      page: this.page,
      limit: this.limit,
      totalDocs,
      totalPages,
    };
  }
}

export default QueryFeatures;
