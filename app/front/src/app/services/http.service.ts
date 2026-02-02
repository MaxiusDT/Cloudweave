import { inject, Injectable, signal } from '@angular/core';
import { HttpClient, HttpHeaders } from '@angular/common/http';
import { Observable } from 'rxjs';
import { LoginPayload, BaseResponse } from '../interfaces/login.interface';
import { context, propagation } from '@opentelemetry/api';

@Injectable({
  providedIn: 'root',
})
export class HttpService {
  private http = inject(HttpClient);
  public $isOnline = signal<boolean>(false);

  setOnlineStatus(status: boolean): void {
    this.$isOnline.set(status);
  }

  healthCheck(): Observable<BaseResponse> {
    const headers = new HttpHeaders({
      traceparent: this.getCurrentTraceHeader(),
    });

    return this.http.get<BaseResponse>('/health', {
      headers,
    });
  }

  sendPost(statusCode: number): Observable<BaseResponse> {
    const headers = new HttpHeaders({
      traceparent: this.getCurrentTraceHeader(),
    });

    return this.http.post<BaseResponse>(
      `/post/${statusCode}`,
      {
        statusCode,
      },
      {
        headers,
      }
    );
  }

  sendGet(statusCode: number): Observable<BaseResponse> {
    const headers = new HttpHeaders({
      traceparent: this.getCurrentTraceHeader(),
    });

    return this.http.get<BaseResponse>(`/get/${statusCode}`, {
      headers,
    });
  }

  login(data: LoginPayload): Observable<BaseResponse> {
    const headers = new HttpHeaders({
      traceparent: this.getCurrentTraceHeader(),
    });

    return this.http.post<BaseResponse>('/login', data, {
      headers,
    });
  }

  register(): Observable<BaseResponse> {
    const headers = new HttpHeaders({
      traceparent: this.getCurrentTraceHeader(),
    });

    return this.http.post<BaseResponse>('/register', {
      headers,
    });
  }

  stressTest(): Observable<BaseResponse> {
    const headers = new HttpHeaders({
      traceparent: this.getCurrentTraceHeader(),
    });

    return this.http.get<BaseResponse>('/stress-cpu', {
      headers,
    });
  }

  getCurrentTraceHeader(): string {
    const carrier: any = {};
    propagation.inject(context.active(), carrier);
    return carrier['traceparent'] ?? '';
  }
}
