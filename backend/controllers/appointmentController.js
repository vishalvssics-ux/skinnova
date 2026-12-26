const Appointment = require("../models/Appointment");
const Doctor = require("../models/Doctor");
const Assessment = require("../models/Assessment");
const Notification = require("../models/Notification");

// POST /api/appointments (Confirm Appointment screen)
const createAppointment = async (req, res, next) => {
  try {
    const {
      doctorId,
      visitType = "In-Person",
      appointmentDate,
      timeSlot,
      shareAiReport = true,
      assessmentId,
      notes = "",
    } = req.body;

    if (!doctorId) {
      return res.status(400).json({
        success: false,
        message: "Please select a doctor",
      });
    }

    if (!appointmentDate || !timeSlot) {
      return res.status(400).json({
        success: false,
        message: "Please select an appointment date and time slot",
      });
    }

    const doctor = await Doctor.findById(doctorId);
    if (!doctor) {
      return res.status(404).json({
        success: false,
        message: "Selected doctor or clinic not found",
      });
    }

    if (!["In-Person", "Video Consult"].includes(visitType)) {
      return res.status(400).json({
        success: false,
        message: "Visit type must be either 'In-Person' or 'Video Consult'",
      });
    }

    // Check slot conflict
    const existingBooking = await Appointment.findOne({
      doctor: doctor._id,
      appointmentDate: appointmentDate.trim(),
      timeSlot: timeSlot.trim(),
      status: { $in: ["pending", "confirmed"] },
    });

    if (existingBooking) {
      return res.status(409).json({
        success: false,
        message: "This time slot is already booked. Please choose another slot.",
      });
    }

    // Attach shared AI screening report if requested
    let sharedAssessmentId = null;
    if (shareAiReport) {
      if (assessmentId) {
        const assessment = await Assessment.findOne({
          _id: assessmentId,
          user: req.user._id,
        });
        if (!assessment) {
          return res.status(404).json({
            success: false,
            message: "Selected AI screening report was not found",
          });
        }
        sharedAssessmentId = assessment._id;
      } else {
        // Default to the user's most recent assessment if none explicitly passed
        const latestAssessment = await Assessment.findOne({
          user: req.user._id,
        }).sort({ assessedAt: -1 });
        if (latestAssessment) {
          sharedAssessmentId = latestAssessment._id;
        }
      }
    }

    const appointment = await Appointment.create({
      user: req.user._id,
      doctor: doctor._id,
      visitType,
      visitSubtitle:
        visitType === "Video Consult" ? "Initial review" : "Dermoscopy exam",
      appointmentDate: appointmentDate.trim(),
      timeSlot: timeSlot.trim(),
      shareAiReport: Boolean(shareAiReport),
      sharedAssessment: sharedAssessmentId,
      notes: notes ? notes.trim() : "",
      status: "confirmed",
    });

    const populated = await Appointment.findById(appointment._id)
      .populate("doctor", "category name clinic address phone website")
      .populate("sharedAssessment", "title location riskLevel confidenceScore assessedAt");

    await Notification.create({
      user: req.user._id,
      type: "appointment_confirmed",
      title: "Appointment confirmed",
      message: `${visitType} visit with ${doctor.name} on ${appointment.appointmentDate} at ${appointment.timeSlot}.`,
      relatedAppointment: appointment._id,
    });

    return res.status(201).json({
      success: true,
      message: "Appointment request submitted successfully.",
      appointment: populated,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/appointments
const getUserAppointments = async (req, res, next) => {
  try {
    const { status } = req.query;
    const filter = { user: req.user._id };

    if (status) {
      filter.status = status;
    }

    const appointments = await Appointment.find(filter)
      .populate("doctor", "category name clinic address phone website")
      .populate("sharedAssessment", "title location riskLevel confidenceScore assessedAt")
      .sort({ appointmentDate: 1, createdAt: -1 });

    return res.status(200).json({
      success: true,
      count: appointments.length,
      appointments,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/appointments/:id
const getAppointmentById = async (req, res, next) => {
  try {
    const appointment = await Appointment.findOne({
      _id: req.params.id,
      user: req.user._id,
    })
      .populate("doctor")
      .populate("sharedAssessment");

    if (!appointment) {
      return res.status(404).json({
        success: false,
        message: "Appointment not found",
      });
    }

    return res.status(200).json({
      success: true,
      appointment,
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/appointments/:id (Reschedule or toggle shareAiReport)
const updateAppointment = async (req, res, next) => {
  try {
    const appointment = await Appointment.findOne({
      _id: req.params.id,
      user: req.user._id,
    });

    if (!appointment) {
      return res.status(404).json({
        success: false,
        message: "Appointment not found",
      });
    }

    if (appointment.status === "cancelled" || appointment.status === "completed") {
      return res.status(400).json({
        success: false,
        message: `Cannot modify a ${appointment.status} appointment`,
      });
    }

    const { visitType, appointmentDate, timeSlot, shareAiReport, assessmentId, notes } =
      req.body;

    const newDate = appointmentDate ? appointmentDate.trim() : appointment.appointmentDate;
    const newSlot = timeSlot ? timeSlot.trim() : appointment.timeSlot;

    if (newDate !== appointment.appointmentDate || newSlot !== appointment.timeSlot) {
      const conflict = await Appointment.findOne({
        _id: { $ne: appointment._id },
        doctor: appointment.doctor,
        appointmentDate: newDate,
        timeSlot: newSlot,
        status: { $in: ["pending", "confirmed"] },
      });

      if (conflict) {
        return res.status(409).json({
          success: false,
          message: "The requested date and time slot is already booked.",
        });
      }

      appointment.appointmentDate = newDate;
      appointment.timeSlot = newSlot;
    }

    if (visitType && ["In-Person", "Video Consult"].includes(visitType)) {
      appointment.visitType = visitType;
      appointment.visitSubtitle =
        visitType === "Video Consult" ? "Initial review" : "Dermoscopy exam";
    }

    if (typeof shareAiReport === "boolean") {
      appointment.shareAiReport = shareAiReport;
      if (!shareAiReport) {
        appointment.sharedAssessment = null;
      }
    }

    if (assessmentId && appointment.shareAiReport) {
      const assessment = await Assessment.findOne({
        _id: assessmentId,
        user: req.user._id,
      });
      if (!assessment) {
        return res.status(404).json({
          success: false,
          message: "Selected AI screening report was not found",
        });
      }
      appointment.sharedAssessment = assessment._id;
    }

    if (notes !== undefined) {
      appointment.notes = String(notes).trim();
    }

    await appointment.save();

    const populated = await Appointment.findById(appointment._id)
      .populate("doctor", "category name clinic address phone website")
      .populate("sharedAssessment", "title location riskLevel confidenceScore assessedAt");

    return res.status(200).json({
      success: true,
      message: "Appointment updated successfully",
      appointment: populated,
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/appointments/:id/cancel
const cancelAppointment = async (req, res, next) => {
  try {
    const appointment = await Appointment.findOne({
      _id: req.params.id,
      user: req.user._id,
    }).populate("doctor", "name");

    if (!appointment) {
      return res.status(404).json({
        success: false,
        message: "Appointment not found",
      });
    }

    if (appointment.status === "cancelled") {
      return res.status(400).json({
        success: false,
        message: "Appointment is already cancelled",
      });
    }

    appointment.status = "cancelled";
    appointment.cancellationReason = req.body.reason
      ? String(req.body.reason).trim()
      : "Cancelled by patient";
    await appointment.save();

    await Notification.create({
      user: req.user._id,
      type: "appointment_cancelled",
      title: "Appointment cancelled",
      message: `Your appointment with ${
        appointment.doctor?.name || "your dermatologist"
      } on ${appointment.appointmentDate} at ${appointment.timeSlot} has been cancelled.`,
      relatedAppointment: appointment._id,
    });

    return res.status(200).json({
      success: true,
      message: "Appointment cancelled successfully",
      appointment,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  createAppointment,
  getUserAppointments,
  getAppointmentById,
  updateAppointment,
  cancelAppointment,
};
