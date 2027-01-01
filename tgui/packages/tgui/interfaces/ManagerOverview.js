import { useBackend, useLocalState } from '../backend';
import { Box, Button, LabeledList, Section } from '../components';
import { Window } from '../layouts';

const formatTime = seconds => {
  const minutes = Math.floor(seconds / 60);
  return `${minutes}:${String(seconds % 60).padStart(2, '0')}`;
};

export const ManagerOverview = props => {
  const { act, data } = useBackend();
  const [showMeltdowns, setShowMeltdowns] = useLocalState('showMeltdowns', true);
  const {
    available_pe,
    quota_progress,
    quota_goal,
    quota_reached,
    qliphoth_meter,
    qliphoth_max,
    next_ordeal,
    ordeal_timelocked,
    extraction_status,
    extraction_seconds,
    meltdowns = [],
  } = data;

  return (
    <Window title="Facility Overview" width={380} height={390}>
      <Window.Content scrollable>
        <Section title="Facility">
          <LabeledList>
            <LabeledList.Item label="Available PE">{available_pe}</LabeledList.Item>
            <LabeledList.Item label="Quota">
              {quota_reached ? 'Reached' : quota_goal
                ? `${quota_progress} / ${quota_goal}` : 'Calculating'}
            </LabeledList.Item>
            <LabeledList.Item label="Qliphoth">
              {qliphoth_meter} / {qliphoth_max}
            </LabeledList.Item>
            <LabeledList.Item label="Next ordeal">
              {next_ordeal ? `${next_ordeal} — next meltdown${
                ordeal_timelocked ? ' if time requirement is met' : ''
              }` : 'Not imminent'}
            </LabeledList.Item>
            <LabeledList.Item label="Next extraction">
              {extraction_status === 'Scheduled'
                ? extraction_seconds > 0
                  ? `Approximately ${formatTime(extraction_seconds)}`
                  : 'Due; awaiting processing'
                : extraction_status}
            </LabeledList.Item>
          </LabeledList>
        </Section>
        <Section
          title={`Active meltdowns (${meltdowns.length})`}
          buttons={
            <Button
              content={showMeltdowns ? 'Hide' : 'Show'}
              onClick={() => setShowMeltdowns(!showMeltdowns)}
            />
          }>
          {showMeltdowns && (meltdowns.length ? meltdowns.map(meltdown => (
            <Box key={meltdown.id} mb={0.5}>
              {meltdown.ref ? (
                <Button
                  icon="video"
                  content={meltdown.name}
                  onClick={() => act('jump', { ref: meltdown.ref })}
                />
              ) : <Box inline bold>{meltdown.name}</Box>}
              {' — '}
              {meltdown.paused ? 'Paused' : `~${formatTime(meltdown.seconds)} remaining`}
            </Box>
          )) : <Box>No active meltdowns.</Box>)}
        </Section>
      </Window.Content>
    </Window>
  );
};
