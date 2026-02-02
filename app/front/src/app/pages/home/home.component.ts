import { AfterViewInit, Component, inject } from '@angular/core';
import { MatIconModule } from '@angular/material/icon';
import { MatTabsModule } from '@angular/material/tabs';
import { LogsComponent } from '../../components/logs/logs.component';
import { StressTestComponent } from '../../components/stress-test/stress-test.component';
import { TracesComponent } from '../../components/traces/traces.component';
import { SnackbarService } from '../../services/snackbar.service';
import { HttpService } from '../../services/http.service';
import { tracer } from '../../../otel-init';
import { context, trace } from '@opentelemetry/api';
import { HeaderComponent } from '../../components/header/header.component';
import { environment } from '../../../environments/environment';

@Component({
  selector: 'app-home',
  imports: [
    MatTabsModule,
    MatIconModule,
    LogsComponent,
    StressTestComponent,
    TracesComponent,
    HeaderComponent,
  ],
  templateUrl: './home.component.html',
  styleUrl: './home.component.scss',
})
export class HomeComponent implements AfterViewInit {
  private snackbar = inject(SnackbarService);
  private httpService = inject(HttpService);
  protected readonly stressTestEnabled = environment.enableStressTest;

  ngAfterViewInit(): void {
    this.healthCheck();

    setInterval(() => {
      this.healthCheck();
    }, 30000);
  }

  protected healthCheck() {
    const span = tracer.startSpan('health_check');
    context.with(trace.setSpan(context.active(), span), () => {
      this.httpService.healthCheck().subscribe({
        next: (response) => {
          span.setStatus({ code: 1 });
          span.end();
          this.snackbar.openSnackBar(
            `Health check successful. Response: ${JSON.stringify(response)}`,
            'Close'
          );
          this.httpService.setOnlineStatus(true);
        },
        error: (error) => {
          span.setStatus({ code: 2, message: error.message });
          span.end();
          this.snackbar.openSnackBar(
            'Health check failed. Please try again.',
            'Close'
          );
          this.httpService.setOnlineStatus(false);
        },
      });
    });
  }
}
