using System.Net;
using System.Net.Mail;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

/// <summary>
/// Delivers transactional email. Without Email:Enabled + SMTP host, delivery is logged only
/// (password-reset still works via DevelopmentResetToken in Development).
/// </summary>
public sealed class EmailSender : IEmailSender
{
    private readonly EmailOptions _options;
    private readonly ILogger<EmailSender> _logger;

    public EmailSender(IOptions<EmailOptions> options, ILogger<EmailSender> logger)
    {
        _options = options.Value ?? new EmailOptions();
        _logger = logger;
    }

    public async Task SendAsync(string toEmail, string subject, string plainTextBody, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(toEmail))
        {
            throw new ArgumentException("Recipient email is required.", nameof(toEmail));
        }

        if (!_options.Enabled || string.IsNullOrWhiteSpace(_options.SmtpHost))
        {
            _logger.LogInformation(
                "Email stub (not sent). To={To} Subject={Subject} BodyLength={Length}",
                toEmail,
                subject,
                plainTextBody?.Length ?? 0);
            return;
        }

        using var message = new MailMessage
        {
            From = new MailAddress(
                string.IsNullOrWhiteSpace(_options.FromAddress) ? "noreply@tuneai.local" : _options.FromAddress,
                string.IsNullOrWhiteSpace(_options.FromDisplayName) ? "TuneAI" : _options.FromDisplayName),
            Subject = subject,
            Body = plainTextBody ?? string.Empty,
            IsBodyHtml = false
        };
        message.To.Add(toEmail.Trim());

        using var client = new SmtpClient(_options.SmtpHost, _options.SmtpPort > 0 ? _options.SmtpPort : 587)
        {
            EnableSsl = _options.UseSsl,
            DeliveryMethod = SmtpDeliveryMethod.Network
        };

        if (!string.IsNullOrWhiteSpace(_options.SmtpUser))
        {
            client.Credentials = new NetworkCredential(_options.SmtpUser, _options.SmtpPassword ?? string.Empty);
        }

        ct.ThrowIfCancellationRequested();
        await client.SendMailAsync(message, ct);
        _logger.LogInformation("Sent email to {To} subject {Subject}", toEmail, subject);
    }
}
