import { Component, inject } from '@angular/core';
import { MatSelectModule } from '@angular/material/select';
import { MatFormFieldModule } from '@angular/material/form-field';
import { SnackbarService } from '../../services/snackbar.service';
import { HttpService } from '../../services/http.service';
import { tracer } from '../../../otel-init';
import { context, trace } from '@opentelemetry/api';
import { MatButtonModule } from '@angular/material/button';

@Component({
  selector: 'app-logs',
  imports: [MatSelectModule, MatFormFieldModule, MatButtonModule],
  templateUrl: './logs.component.html',
  styleUrl: './logs.component.scss',
  standalone: true,
})
export class LogsComponent {
  private snackbar = inject(SnackbarService);
  private httpService = inject(HttpService);
  protected selectedPostStatusCode!: number;
  protected selectedGetStatusCode!: number;

  protected postStatusCodes: { id: number; value: number }[] = [
    {
      id: 1,
      value: 200,
    },
    {
      id: 2,
      value: 500,
    },
  ];

  protected getStatusCodes: { id: number; value: number }[] = [
    {
      id: 1,
      value: 100,
    },
    {
      id: 2,
      value: 404,
    },
  ];

  protected onPostStatusCodeChange(event: any): void {
    this.selectedPostStatusCode = event.value;
  }

  protected onGetStatusCodeChange(event: any): void {
    this.selectedGetStatusCode = event.value;
  }

  protected sendPost(statusCode: number) {
    const span = tracer.startSpan('send_post');
    context.with(trace.setSpan(context.active(), span), () => {
      this.httpService.sendPost(statusCode).subscribe({
        next: (response: any) => {
          span.setStatus({ code: 1 });
          span.end();
          this.snackbar.openSnackBar(
            `POST request successful. Response: ${JSON.stringify(response)}`,
            'Close'
          );
        },
        error: (error: any) => {
          span.setStatus({ code: 2, message: error.message });
          span.end();
          this.snackbar.openSnackBar(
            'POST request failed. Please try again.',
            'Close'
          );
        },
      });
    });
  }

  protected sendGet(statusCode: number) {
    const span = tracer.startSpan('send_get');
    context.with(trace.setSpan(context.active(), span), () => {
      this.httpService.sendGet(statusCode).subscribe({
        next: (response: any) => {
          span.setStatus({ code: 1 });
          span.end();
          this.snackbar.openSnackBar(
            `GET request successful. Response: ${JSON.stringify(response)}`,
            'Close'
          );
        },
        error: (error: any) => {
          span.setStatus({ code: 2, message: error.message });
          span.end();
          this.snackbar.openSnackBar(
            'GET request failed. Please try again.',
            'Close'
          );
        },
      });
    });
  }
}
