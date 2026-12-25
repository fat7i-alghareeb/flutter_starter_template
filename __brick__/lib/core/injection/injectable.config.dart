// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:dio/dio.dart' as _i361;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:{{project_name}}/core/injection/register_module.dart' as _i898;
import 'package:{{project_name}}/core/layout/layout_reader.dart' as _i497;
import 'package:{{project_name}}/core/network/interceptors/custom_dio_interceptor.dart'
    as _i1052;
import 'package:{{project_name}}/core/network/interceptors/error_interceptor.dart'
    as _i752;
import 'package:{{project_name}}/core/network/interceptors/localization_interceptor.dart'
    as _i377;
import 'package:{{project_name}}/core/network/interceptors/memory_aware_interceptor.dart'
    as _i556;
import 'package:{{project_name}}/core/network/interceptors/mock_interceptor.dart'
    as _i870;
import 'package:{{project_name}}/core/network/offline/response_cache.dart'
    as _i808;
import 'package:{{project_name}}/core/notification/notification_coordinator.dart'
    as _i1069;
import 'package:{{project_name}}/core/notification/notification_fcm_service.dart'
    as _i961;
import 'package:{{project_name}}/core/notification/notification_local_service.dart'
    as _i1022;
import 'package:{{project_name}}/core/notification/notification_permission_service.dart'
    as _i566;
import 'package:{{project_name}}/core/notification/notification_timezone_service.dart'
    as _i1017;
import 'package:{{project_name}}/core/notification/push_token_registrar.dart'
    as _i568;
import 'package:{{project_name}}/core/router/app_links.dart' as _i1023;
import 'package:{{project_name}}/core/router/router_config.dart' as _i318;
import 'package:{{project_name}}/core/services/haptics/haptics_service.dart'
    as _i787;
import 'package:{{project_name}}/core/services/localization/locale_service.dart'
    as _i199;
import 'package:{{project_name}}/core/services/onboarding/onboarding_service.dart'
    as _i210;
import 'package:{{project_name}}/core/services/session/auth_manager.dart'
    as _i104;
import 'package:{{project_name}}/core/services/session/auth_state_notifier.dart'
    as _i31;
import 'package:{{project_name}}/core/services/session/jwt_token_storage.dart'
    as _i432;
import 'package:{{project_name}}/core/services/session/pending_action.dart'
    as _i342;
import 'package:{{project_name}}/core/services/storage/storage_service.dart'
    as _i1000;
import 'package:{{project_name}}/core/theme/theme_controller.dart' as _i649;
import 'package:{{project_name}}/features/auth/data/datasources/auth_remote_datasource.dart'
    as _i186;
import 'package:{{project_name}}/features/auth/data/repositories/auth_repository_impl.dart'
    as _i379;
import 'package:{{project_name}}/features/auth/domain/facade/auth_facade.dart'
    as _i513;
import 'package:{{project_name}}/features/auth/domain/repositories/auth_repository.dart'
    as _i382;
import 'package:{{project_name}}/features/auth/presentation/states/auth_bloc.dart'
    as _i232;
import 'package:{{project_name}}/features/root/data/datasources/root_remote_datasource.dart'
    as _i413;
import 'package:{{project_name}}/features/root/data/repositories/root_repository_impl.dart'
    as _i124;
import 'package:{{project_name}}/features/root/domain/facade/root_facade.dart'
    as _i131;
import 'package:{{project_name}}/features/root/domain/repositories/root_repository.dart'
    as _i708;
import 'package:{{project_name}}/features/root/presentation/states/root_bloc.dart'
    as _i569;
import 'package:{{project_name}}/features/root/presentation/ui/widgets/nav_bar/navigation_controller.dart'
    as _i40;
import 'package:{{project_name}}/features/root/presentation/ui/widgets/nav_bar/side_nav_controller.dart'
    as _i198;
import 'package:{{project_name}}/features/showcase_feed/data/feed_data.dart'
    as _i200;
import 'package:{{project_name}}/features/showcase_feed/presentation/states/feed_bloc.dart'
    as _i389;
import 'package:{{project_name}}/features/showcase_feed/presentation/states/feed_item_bloc.dart'
    as _i392;
import 'package:{{project_name}}/features/showcase_feed/presentation/states/feed_preloader.dart'
    as _i1036;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    gh.lazySingleton<_i1000.StorageService>(
      () => registerModule.storageService,
    );
    gh.lazySingleton<_i787.HapticsService>(() => registerModule.haptics);
    gh.lazySingleton<_i497.LayoutReader>(
      () => _i497.LayoutReader(),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i1052.CustomDioInterceptor>(
      () => _i1052.CustomDioInterceptor(),
    );
    gh.lazySingleton<_i752.ErrorInterceptor>(() => _i752.ErrorInterceptor());
    gh.lazySingleton<_i556.MemoryAwareInterceptor>(
      () => _i556.MemoryAwareInterceptor(),
    );
    gh.lazySingleton<_i870.MockInterceptor>(() => _i870.MockInterceptor());
    gh.lazySingleton<_i808.OfflineNotice>(() => _i808.OfflineNotice());
    gh.lazySingleton<_i961.NotificationFcmService>(
      () => _i961.NotificationFcmService(),
    );
    gh.lazySingleton<_i1022.NotificationLocalService>(
      () => _i1022.NotificationLocalService(),
    );
    gh.lazySingleton<_i566.NotificationPermissionService>(
      () => const _i566.NotificationPermissionService(),
    );
    gh.lazySingleton<_i1017.NotificationTimezoneService>(
      () => _i1017.NotificationTimezoneService(),
    );
    gh.lazySingleton<_i1023.LinkDispatcher>(() => _i1023.LinkDispatcher());
    gh.lazySingleton<_i318.AppRouteRegistry>(() => _i318.AppRouteRegistry());
    gh.lazySingleton<_i31.AuthStateNotifier>(() => _i31.AuthStateNotifier());
    gh.lazySingleton<_i342.PendingActionQueue>(
      () => _i342.PendingActionQueue(),
    );
    gh.lazySingleton<_i40.NavigationController>(
      () => _i40.NavigationController(),
    );
    gh.lazySingleton<_i808.ResponseCacheStore>(
      () => _i808.ObjectBoxResponseCacheStore(),
    );
    gh.lazySingleton<_i808.OfflineCacheInterceptor>(
      () => _i808.OfflineCacheInterceptor(
        gh<_i808.ResponseCacheStore>(),
        gh<_i808.OfflineNotice>(),
      ),
    );
    gh.lazySingleton<_i1069.NotificationCoordinator>(
      () => _i1069.NotificationCoordinator(
        gh<_i566.NotificationPermissionService>(),
        gh<_i1017.NotificationTimezoneService>(),
        gh<_i1022.NotificationLocalService>(),
        gh<_i961.NotificationFcmService>(),
      ),
    );
    gh.lazySingleton<_i199.LocaleService>(
      () => _i199.LocaleService(gh<_i1000.StorageService>()),
    );
    gh.lazySingleton<_i210.OnboardingService>(
      () => _i210.OnboardingService(gh<_i1000.StorageService>()),
    );
    gh.lazySingleton<_i432.JwtTokenStorage>(
      () => _i432.JwtTokenStorage(gh<_i1000.StorageService>()),
    );
    gh.lazySingleton<_i649.ThemeController>(
      () => _i649.ThemeController(gh<_i1000.StorageService>()),
    );
    gh.lazySingleton<_i198.SideNavController>(
      () => _i198.SideNavController(gh<_i1000.StorageService>()),
    );
    gh.lazySingleton<_i200.FeedLocalDataSource>(
      () => _i200.FeedLocalDataSource(gh<_i1000.StorageService>()),
    );
    gh.lazySingleton<_i1036.FeedPreloader>(
      () => _i1036.FeedPreloader(
        gh<_i31.AuthStateNotifier>(),
        gh<_i210.OnboardingService>(),
      ),
    );
    gh.lazySingleton<_i377.LocalizationInterceptor>(
      () => _i377.LocalizationInterceptor(gh<_i199.LocaleService>()),
    );
    gh.lazySingleton<_i104.AuthManager>(
      () => _i104.AuthManager(
        storage: gh<_i1000.StorageService>(),
        state: gh<_i31.AuthStateNotifier>(),
        tokenStorage: gh<_i432.JwtTokenStorage>(),
      ),
    );
    gh.lazySingleton<_i318.AppRouterConfig>(
      () => _i318.AppRouterConfig(
        gh<_i31.AuthStateNotifier>(),
        gh<_i210.OnboardingService>(),
        gh<_i318.AppRouteRegistry>(),
        gh<_i1023.LinkDispatcher>(),
      ),
    );
    gh.lazySingleton<_i361.Dio>(
      () => registerModule.dioClient(
        gh<_i870.MockInterceptor>(),
        gh<_i808.OfflineCacheInterceptor>(),
        gh<_i556.MemoryAwareInterceptor>(),
        gh<_i377.LocalizationInterceptor>(),
        gh<_i752.ErrorInterceptor>(),
        gh<_i1052.CustomDioInterceptor>(),
        gh<_i104.AuthManager>(),
        gh<_i432.JwtTokenStorage>(),
      ),
    );
    gh.lazySingleton<_i568.PushTokenRegistrar>(
      () => _i568.PushTokenRegistrar(
        gh<_i361.Dio>(),
        gh<_i31.AuthStateNotifier>(),
      ),
    );
    gh.lazySingleton<_i186.AuthRemoteDataSource>(
      () => _i186.AuthRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i413.RootRemoteDataSource>(
      () => _i413.RootRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i200.FeedRemoteDataSource>(
      () => _i200.FeedRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i200.FeedRepository>(
      () => _i200.FeedRepositoryImpl(
        gh<_i200.FeedRemoteDataSource>(),
        gh<_i200.FeedLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i382.AuthRepository>(
      () => _i379.AuthRepositoryImpl(
        gh<_i186.AuthRemoteDataSource>(),
        gh<_i104.AuthManager>(),
      ),
    );
    gh.lazySingleton<_i708.RootRepository>(
      () => _i124.RootRepositoryImpl(gh<_i413.RootRemoteDataSource>()),
    );
    gh.factory<_i389.FeedBloc>(
      () => _i389.FeedBloc(gh<_i200.FeedRepository>()),
    );
    gh.factory<_i392.FeedItemBloc>(
      () => _i392.FeedItemBloc(gh<_i200.FeedRepository>()),
    );
    gh.lazySingleton<_i513.AuthFacade>(
      () => _i513.AuthFacade(gh<_i382.AuthRepository>()),
    );
    gh.lazySingleton<_i131.RootFacade>(
      () => _i131.RootFacade(gh<_i708.RootRepository>()),
    );
    gh.factory<_i569.RootBloc>(() => _i569.RootBloc(gh<_i131.RootFacade>()));
    gh.factory<_i232.AuthBloc>(
      () => _i232.AuthBloc(
        gh<_i513.AuthFacade>(),
        gh<_i342.PendingActionQueue>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i898.RegisterModule {}
