import { Injectable } from '@angular/core';
import {
  HttpInterceptorFn,
  HttpRequest,
  HttpHandlerFn,
  HttpEvent,
} from '@angular/common/http';
import { Observable } from 'rxjs';

import { context, propagation } from '@opentelemetry/api';

@Injectable()
export class OtelInterceptor {
  static intercept: HttpInterceptorFn = (
    req: HttpRequest<any>,
    next: HttpHandlerFn
  ): Observable<HttpEvent<any>> => {
    const carrier: Record<string, string> = {};
    propagation.inject(context.active(), carrier);

    const cloned = req.clone({
      setHeaders: {
        ...(carrier as Record<string, string>),
      },
    });

    return next(cloned);
  };
}
