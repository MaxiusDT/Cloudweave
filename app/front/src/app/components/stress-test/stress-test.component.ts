import { Component, inject } from '@angular/core';
import { SnackbarService } from '../../services/snackbar.service';
import { HttpService } from '../../services/http.service';
import { tracer } from '../../../otel-init';
import { context, trace } from '@opentelemetry/api';
import { MatButtonModule } from '@angular/material/button';

@Component({
  selector: 'app-stress-test',
  imports: [MatButtonModule],
  templateUrl: './stress-test.component.html',
  styleUrl: './stress-test.component.scss',
  standalone: true,
})
export class StressTestComponent {
  private snackbar = inject(SnackbarService);
  private httpService = inject(HttpService);

  protected stressTest() {
    const span = tracer.startSpan('stress_test');

    context.with(trace.setSpan(context.active(), span), () => {
      this.httpService.stressTest().subscribe({
        next: (response) => {
          span.setStatus({ code: 1 });
          span.end();
          this.snackbar.openSnackBar(
            `Stress test completed. Response: ${JSON.stringify(response)}`,
            'Close'
          );
        },
        error: (error) => {
          span.setStatus({ code: 2, message: error.message });
          span.end();
          this.snackbar.openSnackBar(
            'Stress test failed. Please try again.',
            'Close'
          );
        },
      });
    });
  }
}
