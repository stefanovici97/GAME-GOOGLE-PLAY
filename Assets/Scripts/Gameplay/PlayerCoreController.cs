using System;
using BounceLegacy.Audio;
using BounceLegacy.Data;
using BounceLegacy.Systems;
using UnityEngine;

namespace BounceLegacy.Gameplay
{
    [RequireComponent(typeof(Rigidbody2D), typeof(Collider2D))]
    public sealed class PlayerCoreController : MonoBehaviour
    {
        [Header("Grounding")]
        [SerializeField] private LayerMask groundMask = ~0;
        [SerializeField] private float groundCheckRadius = 0.22f;
        [SerializeField] private Transform groundCheck;

        [Header("Physics")]
        [SerializeField] private float gravity = 32f;
        [SerializeField] private float baseJumpImpulse = 10f;
        [SerializeField] private float maxChargeTime = 0.65f;
        [SerializeField] private float coyoteTime = 0.09f;
        [SerializeField] private float jumpBufferTime = 0.1f;
        [SerializeField] private float nearDeathSpeed = 19f;
        [SerializeField] private float waterStickTime = 0.09f;
        [SerializeField] private float abilityCooldown = 1.15f;

        private Rigidbody2D _rb;
        private CoreType _core = CoreType.Water;
        private bool _isCharging;
        private float _chargeTimer;
        private float _coyoteTimer;
        private float _jumpBufferTimer;
        private float _abilityTimer;
        private float _lastTapAt = -10f;
        private bool _grounded;
        private float _landImpactCooldown;
        private float _waterStickTimer;
        private Vector2 _checkpoint;
        private bool _inputLocked;
        private int _combo;
        private int _bestCombo;

        private float _moveAccel = 24f;
        private float _maxSpeed = 10f;
        private float _friction = 22f;
        private float _jumpMultiplier = 1f;

        public CoreType CurrentCore => _core;
        public Vector2 Velocity => _rb.linearVelocity;
        public int Combo => _combo;
        public int BestCombo => _bestCombo;

        public event Action<string> OnDied;
        public event Action OnReachedExit;
        public event Action<int> OnComboChanged;
        public event Action<float> OnImpact;
        public event Action OnNearDeath;
        public event Action<float, float> OnCameraShake;
        public event Action<CoreType> OnCoreChanged;
        public event Action OnHoopCollected;

        private void Awake()
        {
            _rb = GetComponent<Rigidbody2D>();
            _rb.gravityScale = 0f;
            _checkpoint = transform.position;
            CoreType startingCore = GameStateService.Instance != null ? GameStateService.Instance.GetSelectedCore() : CoreType.Water;
            ApplyCore(startingCore, false);
        }

        private void Update()
        {
            if (_inputLocked)
            {
                return;
            }

            TickTimers(Time.deltaTime);
            HandleInput();

            if (!_grounded && Mathf.Abs(_rb.linearVelocity.y) >= nearDeathSpeed)
            {
                OnNearDeath?.Invoke();
            }
        }

        private void FixedUpdate()
        {
            if (_inputLocked)
            {
                return;
            }

            bool wasGrounded = _grounded;
            float preY = _rb.linearVelocity.y;

            CheckGrounded();
            SimulateMovement(Time.fixedDeltaTime);

            if (!_grounded || !wasGrounded || _landImpactCooldown > 0f)
            {
                return;
            }

            float impact = Mathf.Abs(preY);
            if (impact >= 9f)
            {
                _landImpactCooldown = 0.11f;
                AudioService.Instance?.PlayImpact(Mathf.Clamp01(impact / 20f));
                OnImpact?.Invoke(impact);
                OnCameraShake?.Invoke(Mathf.Clamp(impact / 28f, 0.08f, 0.35f), 0.06f);
            }
        }

        public void ApplyCore(CoreType core, bool notify = true)
        {
            _core = core;
            switch (core)
            {
                case CoreType.Water:
                    _moveAccel = 23f;
                    _maxSpeed = 9f;
                    _friction = 22f;
                    _jumpMultiplier = 0.98f;
                    _waterStickTimer = waterStickTime;
                    break;
                case CoreType.Fire:
                    _moveAccel = 30f;
                    _maxSpeed = 11.2f;
                    _friction = 15.5f;
                    _jumpMultiplier = 1.13f;
                    _waterStickTimer = 0f;
                    break;
                case CoreType.Energy:
                    _moveAccel = 33f;
                    _maxSpeed = 12.8f;
                    _friction = 11f;
                    _jumpMultiplier = 1f;
                    _waterStickTimer = 0f;
                    break;
            }

            if (notify)
            {
                OnCoreChanged?.Invoke(core);
            }
        }

        public void SetCheckpoint(Vector2 checkpoint)
        {
            _checkpoint = checkpoint;
        }

        public void Respawn()
        {
            transform.position = _checkpoint;
            _rb.linearVelocity = Vector2.zero;
            _inputLocked = false;
            _combo = 0;
            OnComboChanged?.Invoke(_combo);
        }

        public void Kill(string reason)
        {
            if (_inputLocked)
            {
                return;
            }

            _inputLocked = true;
            _combo = 0;
            AudioService.Instance?.PlayFail();
            OnComboChanged?.Invoke(_combo);
            OnDied?.Invoke(reason);
        }

        public void TriggerExit()
        {
            OnReachedExit?.Invoke();
        }

        public void CollectHoop()
        {
            _combo += 1;
            if (_combo > _bestCombo)
            {
                _bestCombo = _combo;
            }

            AudioService.Instance?.PlayCollect();
            OnHoopCollected?.Invoke();
            OnComboChanged?.Invoke(_combo);
        }

        private void TickTimers(float dt)
        {
            _coyoteTimer = Mathf.Max(0f, _coyoteTimer - dt);
            _jumpBufferTimer = Mathf.Max(0f, _jumpBufferTimer - dt);
            _abilityTimer = Mathf.Max(0f, _abilityTimer - dt);
            _landImpactCooldown = Mathf.Max(0f, _landImpactCooldown - dt);
            _waterStickTimer = Mathf.Max(0f, _waterStickTimer - dt);
        }

        private void HandleInput()
        {
            if (Input.GetButtonDown("Jump"))
            {
                _isCharging = true;
                _chargeTimer = 0f;
                _jumpBufferTimer = jumpBufferTime;

                float now = Time.time;
                if (now - _lastTapAt <= 0.22f)
                {
                    TriggerAbility();
                }
                _lastTapAt = now;
            }

            if (_isCharging && Input.GetButton("Jump"))
            {
                _chargeTimer = Mathf.Min(maxChargeTime, _chargeTimer + Time.deltaTime);
            }

            if (_isCharging && Input.GetButtonUp("Jump"))
            {
                _isCharging = false;
                TryJump();
            }

            if (Input.GetButtonDown("Ability"))
            {
                TriggerAbility();
            }

            if (Input.GetButtonDown("CoreSwitch"))
            {
                CoreType next = _core == CoreType.Water ? CoreType.Fire : _core == CoreType.Fire ? CoreType.Energy : CoreType.Water;
                ApplyCore(next);
                GameStateService.Instance?.SetSelectedCore(next);
            }
        }

        private void CheckGrounded()
        {
            if (groundCheck != null)
            {
                _grounded = Physics2D.OverlapCircle(groundCheck.position, groundCheckRadius, groundMask) != null;
            }
            else
            {
                _grounded = Physics2D.Raycast(transform.position, Vector2.down, 0.78f, groundMask);
            }

            if (_grounded)
            {
                _coyoteTimer = coyoteTime;
            }
        }

        private void SimulateMovement(float dt)
        {
            Vector2 velocity = _rb.linearVelocity;
            float axis = Input.GetAxisRaw("Horizontal");

            if (Mathf.Abs(axis) > 0.01f)
            {
                velocity.x = Mathf.MoveTowards(velocity.x, axis * _maxSpeed, _moveAccel * dt);
            }
            else
            {
                velocity.x = Mathf.MoveTowards(velocity.x, 0f, _friction * dt);
            }

            velocity.y -= gravity * dt;
            if (_core == CoreType.Water && _grounded && _waterStickTimer > 0f && Mathf.Abs(axis) < 0.01f)
            {
                velocity.x *= 0.88f;
            }

            _rb.linearVelocity = velocity;
        }

        private void TryJump()
        {
            if (!(_grounded || _coyoteTimer > 0f || _jumpBufferTimer > 0f))
            {
                return;
            }

            float ratio = Mathf.Clamp01(_chargeTimer / maxChargeTime);
            float jumpForce = baseJumpImpulse * _jumpMultiplier * (0.65f + ratio * 0.72f);
            Vector2 velocity = _rb.linearVelocity;
            velocity.y = jumpForce;
            _rb.linearVelocity = velocity;
            _jumpBufferTimer = 0f;
            _coyoteTimer = 0f;

            AudioService.Instance?.PlayJump(0.95f + ratio * 0.24f);
            OnCameraShake?.Invoke(0.11f + ratio * 0.22f, 0.07f);
        }

        private void TriggerAbility()
        {
            if (_abilityTimer > 0f)
            {
                return;
            }

            _abilityTimer = abilityCooldown;
            Vector2 velocity = _rb.linearVelocity;
            float facing = Mathf.Sign(Mathf.Abs(velocity.x) < 0.1f ? 1f : velocity.x);

            switch (_core)
            {
                case CoreType.Water:
                    velocity *= 0.75f;
                    AudioService.Instance?.PlayAbilityWater();
                    break;
                case CoreType.Fire:
                    velocity += new Vector2(facing * 6.2f, 4f);
                    AudioService.Instance?.PlayAbilityFire();
                    break;
                case CoreType.Energy:
                    velocity += new Vector2(facing * 8.1f, 2.6f);
                    AudioService.Instance?.PlayAbilityEnergy();
                    break;
            }

            _rb.linearVelocity = velocity;
        }
    }
}
