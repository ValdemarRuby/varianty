import { application } from "controllers/application"

import TimerController from "controllers/timer_controller"
import SelfieController from "controllers/selfie_controller"
import FlakeController from "controllers/flake_controller"
import FitController from "controllers/fit_controller"
import DraftController from "controllers/draft_controller"
import KeepScrollController from "controllers/keep_scroll_controller"
import PointsController from "controllers/points_controller"
import SteadyController from "controllers/steady_controller"

application.register("timer", TimerController)
application.register("selfie", SelfieController)
application.register("flake", FlakeController)
application.register("fit", FitController)
application.register("draft", DraftController)
application.register("keep-scroll", KeepScrollController)
application.register("points", PointsController)
application.register("steady", SteadyController)
