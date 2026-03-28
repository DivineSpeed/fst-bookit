import express from 'express';
import 'dotenv/config'
import cors from 'cors'
import connectDB from './config/db.js'
import authRoutes from './routes/authRoutes.js'
import resourceTypeRoutes from './routes/resourceTypeRoutes.js'
import resourceRoutes from './routes/resourceRoutes.js'
import reservationRoutes from './routes/reservationRoutes.js'
import notificationRoutes from './routes/notificationRoutes.js'
import studentRoutes from './routes/studentRoutes.js'
import issueReportRoutes from './routes/issueReportRoutes.js'
import errorHandler from './middlewares/errorHandler.js'
import { startReminderJob } from './jobs/reminderJob.js'

const app = express()

await connectDB()

//Middlewares
app.use(cors())
app.use(express.json())

//Routes
app.get('/', (req, res)=> res.send("API is Working!"))
app.use('/api/auth', authRoutes)
app.use('/api/resource-types', resourceTypeRoutes)
app.use('/api/resources', resourceRoutes)
app.use('/api/reservations', reservationRoutes)
app.use('/api/notifications', notificationRoutes)
app.use('/api/students', studentRoutes)
app.use('/api/issues', issueReportRoutes)

// Error handler — must be registered LAST, after all routes
app.use(errorHandler)


const PORT = process.env.PORT || 3000;

app.listen(PORT, ()=>{
    console.log("server is running on port " + PORT);

    // Start the reservation reminder cron job
    //startReminderJob();
})

export default app;