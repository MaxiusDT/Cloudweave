import { ApplicationConfig, provideZoneChangeDetection } from '@angular/core';
import { PreloadAllModules, provideRouter, withComponentInputBinding, withHashLocation, withInMemoryScrolling, withNavigationErrorHandler, withPreloading, withRouterConfig, withViewTransitions } from '@angular/router';

import { routes } from './app.routes';
import { provideHttpClient, withInterceptors, withInterceptorsFromDi } from '@angular/common/http';
import { BaseUrlInterceptor } from './interceptors/base-url.interceptor';
import { OtelInterceptor } from './interceptors/otel-interceptor';

export const appConfig: ApplicationConfig = {
  providers: [provideZoneChangeDetection({ eventCoalescing: true }),
    provideHttpClient(withInterceptorsFromDi(), withInterceptors([
        BaseUrlInterceptor.intercept,
        OtelInterceptor.intercept,
      ]),),
    provideRouter(
      routes,
      withHashLocation(), // enables hash location strategy for routing
      withComponentInputBinding(), // provides the ability to bind component inputs to router parameters
      withInMemoryScrolling({ scrollPositionRestoration: 'enabled' }), // scrolls to the top of the page when navigating to a new route
      withPreloading(PreloadAllModules), // preloads all lazy loaded modules
      withNavigationErrorHandler(console.error), // logs navigation errors to the console
      withRouterConfig({ defaultQueryParamsHandling: 'merge', onSameUrlNavigation: 'reload' }), // configures the router to merge query params and reload the same URL
      withViewTransitions(), // enables view transitions for smoother navigation
    ),]
};
