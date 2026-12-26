const path = require("path");
require("dotenv").config({ path: path.join(__dirname, "..", ".env") });
const connectDB = require("../config/db");
const Doctor = require("../models/Doctor");
const Education = require("../models/Education");

const defaultDoctors = [
  {
    category: "Board-Certified Dermatologist",
    name: "Dr. Karthik S, MD",
    clinic: "City Dermatology & Laser Center",
    specialization: "Dermoscopy, Mole Mapping & Skin Cancer Triage",
    address: "420 Oakridge Medical Plaza, Suite 3B",
    city: "San Francisco",
    phone: "(415) 555-0194",
    website: "https://citydermatology.example.org",
    visitTypes: ["In-Person", "Video Consult"],
    availableDays: ["Mon", "Tue", "Wed", "Fri"],
    availableTimeSlots: ["09:30 AM", "11:15 AM", "02:00 PM", "04:15 PM"],
    rating: 4.9,
    acceptingNewPatients: true,
  },
  {
    category: "Hospital Dermatology Unit",
    name: "Bayview Medical Clinic",
    clinic: "Dr. Marcus Vance - Dermoscopy & Screening",
    specialization: "Hospital Dermatology & Lesion Biopsy",
    address: "880 Harbor View Ave, Building C",
    city: "San Francisco",
    phone: "(415) 555-0248",
    website: "https://bayviewmedical.example.org",
    visitTypes: ["In-Person", "Video Consult"],
    availableDays: ["Mon", "Tue", "Thu", "Fri"],
    availableTimeSlots: ["09:30 AM", "11:15 AM", "02:00 PM", "04:15 PM"],
    rating: 4.8,
    acceptingNewPatients: true,
  },
  {
    category: "Board-Certified Dermatologist",
    name: "Dr. Elena Rostova, MD",
    clinic: "Pacific Skin & Melanoma Institute",
    specialization: "Pigmented Lesions & Digital Dermoscopy",
    address: "1150 Sutter Medical Center, Floor 4",
    city: "San Francisco",
    phone: "(415) 555-0312",
    website: "https://pacificskin.example.org",
    visitTypes: ["In-Person", "Video Consult"],
    availableDays: ["Mon", "Wed", "Thu", "Fri"],
    availableTimeSlots: ["10:00 AM", "11:30 AM", "01:30 PM", "03:45 PM"],
    rating: 4.9,
    acceptingNewPatients: true,
  },
];

const defaultEducation = [
  // ABCDE Mole-Checking Guide
  {
    section: "abcde",
    order: 1,
    letter: "A",
    title: "Asymmetry",
    description: "One half of the spot does not match the other half.",
  },
  {
    section: "abcde",
    order: 2,
    letter: "B",
    title: "Border",
    description:
      "Edges are irregular, scalloped, notched, or poorly defined.",
  },
  {
    section: "abcde",
    order: 3,
    letter: "C",
    title: "Color",
    description:
      "Multiple shades of brown, tan, black, red, white, or blue.",
  },
  {
    section: "abcde",
    order: 4,
    letter: "D",
    title: "Diameter",
    description:
      "Larger than 6 mm across, though melanomas can be smaller.",
  },
  {
    section: "abcde",
    order: 5,
    letter: "E",
    title: "Evolving",
    description:
      "Changing in size, shape, color, or starting to itch or bleed.",
  },

  // Sun Protection & Daily Skin Health Tips
  {
    section: "sun_protection",
    order: 1,
    title: "Daily broad-spectrum SPF",
    subtitle: "Broad-spectrum SPF 30+ daily",
    description:
      "Apply SPF 30+ every morning, even on overcast days, and reapply every two hours outdoors.",
    isFeaturedTip: true,
  },
  {
    section: "sun_protection",
    order: 2,
    title: "Broad-spectrum SPF 30+ daily",
    subtitle: "UV protection essentials",
    description:
      "Wear UV-protective clothing, seek shade between 10 AM and 4 PM, and avoid indoor tanning beds.",
    isFeaturedTip: false,
  },

  // Common Skin Conditions
  {
    section: "condition",
    order: 1,
    title: "Common skin conditions",
    subtitle: "Benign nevi, keratosis, and warning signs",
    details: [
      "Benign nevi: Common moles that are usually harmless.",
      "Keratosis: Skin growths that may appear rough, thickened, or scaly.",
      "Warning signs: Changes in size, shape, color, itching, or bleeding should be evaluated by a dermatologist.",
      "A healthcare professional should assess any suspicious or changing skin lesion.",
    ],
  },

  // Frequently Asked Questions
  {
    section: "faq",
    order: 1,
    title: "Frequently asked questions",
    subtitle: "How EfficientNet & Grad-CAM work",
    details: [
      "What is EfficientNet? It is a deep learning image classification architecture that can be used to analyse skin lesion images.",
      "What is Grad-CAM? It is a visualization technique that highlights image regions that influence a model's prediction.",
      "Can Skinova diagnose skin cancer? No. Skinova provides preliminary screening support and does not replace professional medical diagnosis.",
      "Should I consult a dermatologist? Consult a healthcare professional if you notice a suspicious or changing skin lesion.",
    ],
  },
];

const seedDefaultsIfEmpty = async () => {
  const doctorCount = await Doctor.countDocuments();
  if (doctorCount === 0) {
    await Doctor.insertMany(defaultDoctors);
    console.log(`Seeded ${defaultDoctors.length} default doctors.`);
  }

  const educationCount = await Education.countDocuments();
  if (educationCount === 0) {
    await Education.insertMany(defaultEducation);
    console.log(`Seeded ${defaultEducation.length} default education items.`);
  }
};

// Allow standalone CLI execution: `npm run seed`
if (require.main === module) {
  (async () => {
    try {
      await connectDB();
      await seedDefaultsIfEmpty();
      console.log("Database seeding complete.");
      process.exit(0);
    } catch (error) {
      console.error("Seeding failed:", error);
      process.exit(1);
    }
  })();
}

module.exports = {
  defaultDoctors,
  defaultEducation,
  seedDefaultsIfEmpty,
};
