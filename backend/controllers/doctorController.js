const Doctor = require("../models/Doctor");
const Appointment = require("../models/Appointment");

// GET /api/doctors (Find Doctors screen)
const getDoctors = async (req, res, next) => {
  try {
    const { q, category, city, visitType } = req.query;
    const filter = { isActive: true };

    if (category) {
      filter.category = { $regex: category, $options: "i" };
    }
    if (city) {
      filter.city = { $regex: city, $options: "i" };
    }
    if (visitType) {
      filter.visitTypes = visitType;
    }
    if (q) {
      filter.$or = [
        { name: { $regex: q, $options: "i" } },
        { clinic: { $regex: q, $options: "i" } },
        { address: { $regex: q, $options: "i" } },
        { category: { $regex: q, $options: "i" } },
        { specialization: { $regex: q, $options: "i" } },
      ];
    }

    const doctors = await Doctor.find(filter).sort({ rating: -1, name: 1 });

    return res.status(200).json({
      success: true,
      count: doctors.length,
      doctors,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/doctors/:id
const getDoctorById = async (req, res, next) => {
  try {
    const doctor = await Doctor.findById(req.params.id);

    if (!doctor) {
      return res.status(404).json({
        success: false,
        message: "Doctor or clinic not found",
      });
    }

    return res.status(200).json({
      success: true,
      doctor,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/doctors/:id/slots?date=YYYY-MM-DD (Appointment screen time slots)
const getDoctorAvailableSlots = async (req, res, next) => {
  try {
    const doctor = await Doctor.findById(req.params.id);

    if (!doctor) {
      return res.status(404).json({
        success: false,
        message: "Doctor or clinic not found",
      });
    }

    const date =
      req.query.date || new Date().toISOString().split("T")[0];

    const bookedAppointments = await Appointment.find({
      doctor: doctor._id,
      appointmentDate: date,
      status: { $in: ["pending", "confirmed"] },
    }).select("timeSlot");

    const bookedSet = new Set(bookedAppointments.map((appt) => appt.timeSlot));

    const slots = doctor.availableTimeSlots.map((slot) => ({
      timeSlot: slot,
      isAvailable: !bookedSet.has(slot),
    }));

    return res.status(200).json({
      success: true,
      doctorId: doctor._id,
      doctorName: doctor.name,
      date,
      visitTypes: doctor.visitTypes,
      slots,
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/doctors (Add new doctor / clinic)
const createDoctor = async (req, res, next) => {
  try {
    const doctor = await Doctor.create(req.body);
    return res.status(201).json({
      success: true,
      message: "Doctor added successfully",
      doctor,
    });
  } catch (error) {
    next(error);
  }
};

// PUT /api/doctors/:id
const updateDoctor = async (req, res, next) => {
  try {
    const doctor = await Doctor.findByIdAndUpdate(
      req.params.id,
      { $set: req.body },
      { new: true, runValidators: true }
    );

    if (!doctor) {
      return res.status(404).json({
        success: false,
        message: "Doctor or clinic not found",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Doctor updated successfully",
      doctor,
    });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/doctors/:id
const deleteDoctor = async (req, res, next) => {
  try {
    const doctor = await Doctor.findByIdAndDelete(req.params.id);

    if (!doctor) {
      return res.status(404).json({
        success: false,
        message: "Doctor or clinic not found",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Doctor removed successfully",
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getDoctors,
  getDoctorById,
  getDoctorAvailableSlots,
  createDoctor,
  updateDoctor,
  deleteDoctor,
};
