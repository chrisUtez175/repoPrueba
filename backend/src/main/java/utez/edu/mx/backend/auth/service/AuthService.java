package utez.edu.mx.backend.auth.service;

import lombok.RequiredArgsConstructor;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import utez.edu.mx.backend.User.model.User;
import utez.edu.mx.backend.User.model.UserRepository;
import utez.edu.mx.backend.auth.controller.LoginRequest;
import utez.edu.mx.backend.auth.controller.RegisterRequest;
import utez.edu.mx.backend.auth.controller.RegisterCamareraRequest;
import utez.edu.mx.backend.auth.controller.TokenResponse;
import utez.edu.mx.backend.auth.controller.UserResponse;
import utez.edu.mx.backend.auth.repository.Token;
import utez.edu.mx.backend.auth.repository.TokenRespository;

import java.util.List;

@Service
@RequiredArgsConstructor
public class AuthService {
    private final UserRepository userRepository;
    private final TokenRespository tokenRespository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final AuthenticationManager authenticationManager;
    private  UserResponse userResponse;

    public TokenResponse register(RegisterRequest request){
        var user = User.builder()
                .name(request.name())
                .email(request.email())
                .status(true)
                .password(passwordEncoder.encode(request.password()))
                .role(request.role() != null ? request.role() : User.Role.CAMARERA)
                .build();
        var savedUser = userRepository.save(user);
        var jwtToken = jwtService.generateToken(user);
        var refreshToken = jwtService.generateRefreshToken(user);
        savedUserToken(savedUser, jwtToken);
        return new TokenResponse(jwtToken, refreshToken, UserResponse.fromEntity(savedUser));
    }

    public TokenResponse registerCamarera(RegisterCamareraRequest request){
        var user = User.builder()
                .name(request.name())
                .email(request.email())
                .status(true)
                .password(passwordEncoder.encode(request.password()))
                .role(User.Role.CAMARERA)
                .build();
        var savedUser = userRepository.save(user);
        var jwtToken = jwtService.generateToken(user);
        var refreshToken = jwtService.generateRefreshToken(user);
        savedUserToken(savedUser, jwtToken);
        return new TokenResponse(jwtToken, refreshToken, UserResponse.fromEntity(savedUser));
    }

    public TokenResponse login(LoginRequest request){
        authenticationManager.authenticate(
                new UsernamePasswordAuthenticationToken(
                        request.email(),
                        request.password()
                )
        );
        var user = userRepository.findByEmail(request.email())
                .orElseThrow();
        var jwtToken = jwtService.generateToken(user);
        var refreshToken = jwtService.generateRefreshToken(user);
        revokeAllUserTokens(user);
        savedUserToken(user, jwtToken);
        return new TokenResponse(jwtToken, refreshToken, UserResponse.fromEntity(user));
    }

    public void savedUserToken(User user, String jwtToken) {
        var token = Token.builder()
                .user(user)
                .token(jwtToken)
                .tokenType(Token.TokenType.BEARER)
                .expired(false)
                .revoked(false)
                .build();
        tokenRespository.save(token);
    }

    public void revokeAllUserTokens(final User user){
        final List<Token> validUserTokens = tokenRespository.findAllByUserIdAndExpiredFalseAndRevokedFalse(user.getId());
        if(!validUserTokens.isEmpty()){
            for (final Token token : validUserTokens) {
                token.setExpired(true);
                token.setRevoked(true);
            }
            tokenRespository.saveAll(validUserTokens);
        }
    }

    public TokenResponse refreshToken(final String authHeader){
        if(authHeader == null || !authHeader.startsWith("Bearer ")){
            throw new IllegalArgumentException("Invalid Bearer token");
        }

        final String refreshToken = authHeader.substring(7);
        final String userEmail = jwtService.extractUsername(refreshToken);

        if(userEmail == null){
            throw new IllegalArgumentException("Invalid Refresh token");
        }

        final User user = userRepository.findByEmail(userEmail)
                .orElseThrow(() -> new UsernameNotFoundException(userEmail));

        if(!jwtService.isTokenValid(refreshToken, user)){
            throw new IllegalArgumentException("Invalid Refresh token");
        }

        final String accessToken = jwtService.generateToken(user);
        revokeAllUserTokens(user);
        savedUserToken(user, accessToken);
        return new TokenResponse(accessToken, refreshToken, UserResponse.fromEntity(user));
    }

    public void logout(final String authHeader) {
        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
            throw new IllegalArgumentException("Token No Encontrado");
        }

        final String jwtToken = authHeader.substring(7);
        final Token foundToken = tokenRespository.findByToken(jwtToken)
                .orElseThrow(() -> new IllegalArgumentException("Token No Encontrado"));
        foundToken.setExpired(true);
        foundToken.setRevoked(true);
        tokenRespository.save(foundToken);
    }

    public void updateFcmToken(User user, String fcmToken) {
        user.setFcmToken(fcmToken);
        userRepository.save(user);
    }

}
