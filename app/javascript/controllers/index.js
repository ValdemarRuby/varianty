import { application } from "controllers/application"

import TimerController from "controllers/timer_controller"
import SelfieController from "controllers/selfie_controller"

application.register("timer", TimerController)
application.register("selfie", SelfieController)
