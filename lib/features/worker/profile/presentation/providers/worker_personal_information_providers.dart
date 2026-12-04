
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/worker_personal_information_controller.dart';
import '../controllers/worker_personal_information_state.dart';

final workerPersonalInformationControllerProvider =
    NotifierProvider<
      WorkerPersonalInformationController,
      WorkerPersonalInformationState
    >(
      WorkerPersonalInformationController.new,
    );
