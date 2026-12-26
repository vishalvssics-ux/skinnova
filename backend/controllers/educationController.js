const Education = require("../models/Education");

// GET /api/education (Learn screen: ABCDE guide, Sun Protection, Common Conditions, FAQs)
const getEducationContent = async (req, res, next) => {
  try {
    const { section } = req.query;
    const filter = { isActive: true };

    if (section) {
      filter.section = section;
    }

    const items = await Education.find(filter).sort({ section: 1, order: 1 });

    if (section) {
      return res.status(200).json({
        success: true,
        section,
        count: items.length,
        items,
      });
    }

    const abcdeGuide = items.filter((item) => item.section === "abcde");
    const sunProtection = items.filter((item) => item.section === "sun_protection");
    const conditions = items.filter((item) => item.section === "condition");
    const faqs = items.filter((item) => item.section === "faq");

    return res.status(200).json({
      success: true,
      education: {
        abcdeGuide,
        sunProtection,
        conditions,
        faqs,
      },
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/education/daily-tip (Home screen Skin Health Tip card)
const getDailySkinTip = async (_req, res, next) => {
  try {
    const tip =
      (await Education.findOne({
        section: "sun_protection",
        isFeaturedTip: true,
        isActive: true,
      }).sort({ order: 1 })) ||
      (await Education.findOne({
        section: "sun_protection",
        isActive: true,
      }).sort({ order: 1 }));

    return res.status(200).json({
      success: true,
      tip: tip || {
        title: "Daily broad-spectrum SPF",
        description:
          "Apply SPF 30+ every morning, even on overcast days, and reapply every two hours outdoors.",
      },
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/education (Create new education item)
const createEducationItem = async (req, res, next) => {
  try {
    const item = await Education.create(req.body);
    return res.status(201).json({
      success: true,
      message: "Education item created successfully",
      item,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getEducationContent,
  getDailySkinTip,
  createEducationItem,
};
