package com.steptrack.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.ses.SesClient;
import software.amazon.awssdk.services.ses.model.Body;
import software.amazon.awssdk.services.ses.model.Content;
import software.amazon.awssdk.services.ses.model.Destination;
import software.amazon.awssdk.services.ses.model.Message;
import software.amazon.awssdk.services.ses.model.SendEmailRequest;

/**
 * Triển khai thực tế của {@link EmailService} dựa trên AWS SES. Dùng credential provider
 * chain mặc định của SDK - khi chạy trên instance EC2 mà app này được deploy, nó sẽ phân
 * giải ra IAM role gắn với instance đó (xem AWS_OPERATIONS.md), nên không có access key nào
 * từng được lưu trong `.env`. {@code fromAddress} phải là một SES identity đã được xác minh
 * từ trước, nếu không mọi lần gửi đều thất bại - xem deployment runbook để biết bước xác
 * minh một lần trên console.
 *
 * <p>Bị loại khỏi profile {@code test} - {@link StubEmailService} đảm nhiệm thay ở đó, nên
 * {@code mvn verify} không bao giờ gửi email thật.
 */
@Service
@Profile("!test")
public class SesEmailService implements EmailService {

    private final SesClient client;
    private final String fromAddress;

    public SesEmailService(
            @Value("${aws.ses.region}") String region,
            @Value("${app.mail.from-address}") String fromAddress) {
        this.client = SesClient.builder().region(Region.of(region)).build();
        this.fromAddress = fromAddress;
    }

    @Override
    public void sendVerificationCode(String toEmail, String code) {
        SendEmailRequest request = SendEmailRequest.builder()
                .source(fromAddress)
                .destination(Destination.builder().toAddresses(toEmail).build())
                .message(Message.builder()
                        .subject(Content.builder().data("Your Steptrack verification code").build())
                        .body(Body.builder()
                                .text(Content.builder()
                                        .data("Your verification code is: " + code
                                                + "\n\nThis code expires in 15 minutes.")
                                        .build())
                                .build())
                        .build())
                .build();
        client.sendEmail(request);
    }

    @Override
    public void sendPasswordResetCode(String toEmail, String code) {
        SendEmailRequest request = SendEmailRequest.builder()
                .source(fromAddress)
                .destination(Destination.builder().toAddresses(toEmail).build())
                .message(Message.builder()
                        .subject(Content.builder().data("Your Steptrack password reset code").build())
                        .body(Body.builder()
                                .text(Content.builder()
                                        .data("Your password reset code is: " + code
                                                + "\n\nThis code expires in 15 minutes. If you didn't request this, you can ignore this email.")
                                        .build())
                                .build())
                        .build())
                .build();
        client.sendEmail(request);
    }

    @Override
    public void sendEmailChangedNotice(String toOldEmail, String newEmail) {
        SendEmailRequest request = SendEmailRequest.builder()
                .source(fromAddress)
                .destination(Destination.builder().toAddresses(toOldEmail).build())
                .message(Message.builder()
                        .subject(Content.builder().data("Your Steptrack account email was changed").build())
                        .body(Body.builder()
                                .text(Content.builder()
                                        .data("Your Steptrack account email was changed to " + newEmail
                                                + ".\n\nIf you didn't make this change, contact support immediately.")
                                        .build())
                                .build())
                        .build())
                .build();
        client.sendEmail(request);
    }
}
