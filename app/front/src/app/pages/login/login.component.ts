import { AfterViewInit, Component, inject, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { SnackbarService } from '../../services/snackbar.service';
import { HttpService } from '../../services/http.service';
import { tracer } from '../../../otel-init';
import { context, trace } from '@opentelemetry/api';

@Component({
  selector: 'app-login',
  imports: [
    ReactiveFormsModule,
    MatFormFieldModule,
    MatInputModule,
    MatIconModule,
    MatButtonModule,
  ],
  templateUrl: './login.component.html',
  styleUrl: './login.component.scss',
  standalone: true,
})
export class LoginComponent implements AfterViewInit {
  private fb = inject(FormBuilder).nonNullable;
  private snackbar = inject(SnackbarService);
  private httpService = inject(HttpService);
  protected $hide = signal(true);
  private formStartTime!: number;

  protected loginForm = this.fb.group({
    email: ['yaxu@amundi.com', [Validators.required, Validators.email]],
    password: ['yaxu123', Validators.required],
  });

  ngAfterViewInit(): void {
    this.formStartTime = performance.now();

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
        },
        error: (error) => {
          span.setStatus({ code: 2, message: error.message });
          span.end();
          this.snackbar.openSnackBar(
            'Health check failed. Please try again.',
            'Close'
          );
        },
      });
    });
  }

  protected onSubmit() {
    const span = tracer.startSpan('submit_login');

    context.with(trace.setSpan(context.active(), span), () => {
      const duration = (performance.now() - this.formStartTime).toFixed(0);
      span.setAttribute('form.duration', duration);

      if (this.loginForm.valid) {
        this.httpService.login(this.loginForm.value).subscribe({
          next: () => {
            span.setStatus({ code: 1 });
            span.end();
            this.snackbar.openSnackBar('Login successful!', 'Close');
          },
          error: (error) => {
            span.setStatus({ code: 2, message: error.message });
            span.end();
            this.snackbar.openSnackBar(
              'Login failed. Please try again.',
              'Close'
            );
          },
        });
      } else {
        span.setStatus({ code: 2, message: 'Form invalid' });
        span.end();
      }

      this.$hide.set(true);
    });
  }

  protected register() {
    const span = tracer.startSpan('submit_login');

    context.with(trace.setSpan(context.active(), span), () => {
      span.setAttribute('form.action', 'register');

      this.httpService.register().subscribe({
        next: () => {
          span.setStatus({ code: 1 });
          span.end();
          this.snackbar.openSnackBar('Registration successful!', 'Close');
        },
        error: (error) => {
          span.setStatus({ code: 2, message: error.message });
          span.end();
          this.snackbar.openSnackBar(
            'Registration not implemented yet. Please try again later.',
            'Close'
          );
        },
      });
    });
  }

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

  private handleTooManyHealthCheckFailures() {
    this.snackbar.openSnackBar(
      'Too many health check failures. Please try again later.',
      'Close'
    );
  }
}
